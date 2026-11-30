/* Reduce a furb_cli --trace stream to a CDL.
 * Flag bits are listed below; tools/disasm.py reads the result.
 *   cc -O2 -o build/trace_cdl tools/trace_cdl.c
 *   build/trace_cdl OUT [--merge] [--regs 4107=07,4108=0B,...] < trace
 * --watch PC (hex): also write "WATCH a bg" to OUT.watch each time PC executes, where
 * a = the A register and bg = the last value stored to $2016 (scene background bank).
 * --vram: also write "VRAMW bg addr value origin" to OUT.watch for every CPU write to $2007
 * that lands in a nametable ($2000-$2FFF, attribute tables excluded), bg as for --watch.
 * origin is R if the value was read from the stored nametables in ROM ($0A000-$0C3FF,
 * directly or via the VRAM queue at $0300) and C otherwise (an immediate, RAM, a tile
 * table elsewhere in ROM, or any arithmetic on it) -- a simple
 * data-flow tracking of the last loaded value, conservative towards C.
 * --regs gives the banking registers' values when the trace starts (needed when the
 * run starts from a savestate rather than power-on; tools/cover.sh fills it in).
 * Writes OUT.cdl (131072 flag bytes) and OUT.idx (text lines: "WIN bank window",
 * "EXEC bank<<4|window count", "READ bank<<4|window count", "IND pc target", "XREF off target";
 * merged with any existing files when --merge). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define F_OPCODE 0x01
#define F_OPERAND 0x02
#define F_DATA 0x04
#define F_INDIRECT 0x08
#define F_CALL 0x10
#define F_PLAIN 0x20
#define F_INDEXED 0x40
#define F_DMA 0x80
#define ROMSZ 0x20000

static unsigned char cdl[ROMSZ];
static unsigned char win[16][4];
static long execw[16][4], readw[16][4]; /* opcodes executed / data bytes read per (bank, window) */
static unsigned short indpairs[4096][2]; static int nind;
/* xref[o] = 1 + ROM offset that the instruction at ROM offset o referred to (JSR/JMP target or
 * the base of an absolute data operand); 0 = none / not in ROM. */
static int xref[ROMSZ];
static int r4100, r4105, r4107, r4108 = 1, r4109 = 0xFE, r410A, r410B, scrambled = 1;

/* Same model as tools/vt03.py BankState.banks(): PS selects a window of 64 >> PS
 * banks (256 for PS = 7); outer bits above the window come from $410A/$4100. */
static void banks(int *b) {
	int ps = r410B & 7, window = ps == 7 ? 256 : 64 >> ps;
	int outer = ((r4100 >> 4) << 8 | r410A); outer -= outer % window;
	int c000 = (r410B & 0x40) ? r4109 : window - 2;
	int sel[4] = { r4107, r4108, c000, window - 1 };
	for (int i = 0; i < 4; i++) b[i] = (outer + sel[i] % window) % 16;
	if (r4105 & 0x40) { int t = b[0]; b[0] = b[2]; b[2] = t; }
}
static int romoff(int a) { int b[4]; if (a < 0x8000) return -1; banks(b); return b[(a - 0x8000) >> 13] * 0x2000 + (a & 0x1FFF); }
static int hx(const char *s, int n) { int v = 0; for (int i = 0; i < n; i++) { char c = s[i]; v = v * 16 + (c <= '9' ? c - '0' : c - 'A' + 10); } return v; }
static int ishex(const char *s, int n) { for (int i = 0; i < n; i++) if (!((s[i] >= '0' && s[i] <= '9') || (s[i] >= 'A' && s[i] <= 'F'))) return 0; return 1; }
static void wr(int a, int v) {
	switch (a) {
	case 0x4100: r4100 = v; break; case 0x4105: r4105 = v; break; case 0x4107: r4107 = v; break;
	case 0x4108: r4108 = v; break; case 0x4109: r4109 = v; break; case 0x410A: r410A = v; break;
	case 0x410B: r410B = v; break; case 0x4169: scrambled = !(v & 1); break;
	default:
		if (a >= 0x8000 && a <= 0x9FFF && !(r410B & 8)) {
			if (!(a & 1)) r4105 = v & ~0x20;
			else { int p = r4105 & 7; if (p == 6) r4107 = v; if (p == 7) r4108 = v; }
		}
	}
}
static void addind(int pc, int t) {
	for (int i = 0; i < nind; i++) if (indpairs[i][0] == pc && indpairs[i][1] == t) return;
	if (nind < 4096) { indpairs[nind][0] = pc; indpairs[nind][1] = t; nind++; }
}
int main(int argc, char **argv) {
	if (argc < 2) { fprintf(stderr, "usage: trace_cdl OUT [--merge] < trace\n"); return 1; }
	char path[1024]; int merge = 0, watch = -1, last2016 = -1, vramlog = 0; FILE *wf = NULL;
	for (int i = 2; i < argc; i++) {
		if (!strcmp(argv[i], "--merge")) merge = 1;
		else if (!strcmp(argv[i], "--watch") && i + 1 < argc) watch = (int)strtol(argv[++i], NULL, 16);
		else if (!strcmp(argv[i], "--vram")) vramlog = 1;
		else if (!strcmp(argv[i], "--regs") && i + 1 < argc) {
			char *p = argv[++i];
			while (*p) { int a, v, n; if (sscanf(p, "%x=%x%n", &a, &v, &n) != 2) break; wr(a, v); p += n; if (*p == ',') p++; }
		}
	}
	if (merge) {
		snprintf(path, sizeof path, "%s.cdl", argv[1]); FILE *f = fopen(path, "rb");
		if (f) { fread(cdl, 1, ROMSZ, f); fclose(f); }
		snprintf(path, sizeof path, "%s.idx", argv[1]); f = fopen(path, "r");
		if (f) { char t[8]; int x, y; while (fscanf(f, "%7s %x %x", t, &x, &y) == 3) {
			if (!strcmp(t, "EXEC")) { int bw = x; execw[bw >> 4][bw & 3] += y; }
			else if (!strcmp(t, "READ")) { int bw = x; readw[bw >> 4][bw & 3] += y; }
			else if (!strcmp(t, "IND")) addind(x, y); else if (!strcmp(t, "XREF")) { if (x < ROMSZ && !xref[x]) xref[x] = y + 1; } else if (x < 16) win[x][(y - 0x8000) >> 13] = 1; } fclose(f); }
	}
	static char line[512]; long n = 0; int dmamid = 0, dmalen = 256;
	int lastsrc = 'C'; static int qorigin[256];      /* --vram origin tracking */
	for (int i = 0; i < 256; i++) qorigin[i] = 'C';
	if (watch >= 0 || vramlog) { snprintf(path, sizeof path, "%s.watch", argv[1]); wf = fopen(path, "w"); }
	while (fgets(line, sizeof line, stdin)) {
		size_t L = strlen(line);
		if (L < 60 || !ishex(line, 4) || line[4] != ' ') continue;
		char *A = strstr(line, " A:"); if (!A) continue;
		n++;
		int pc = hx(line, 4), nb = 0;
		for (int i = 0; i < 3; i++) if (ishex(line + 6 + i * 3, 2) && line[8 + i * 3] == ' ') nb++; else break;
		char *mn = line + 16; char *rest = line + 20;
		int ra = hx(A + 3, 2), rx = hx(A + 8, 2), ry = hx(A + 13, 2);
		int b[4]; banks(b); for (int w = 0; w < 4; w++) win[b[w]][w] = 1;
		if (wf && pc == watch) fprintf(wf, "WATCH %02X %02X\n", ra, last2016 & 0xFF);
		int o = romoff(pc);
		if (o >= 0) {
			execw[o >> 13][(pc - 0x8000) >> 13]++;
			cdl[o] |= F_OPCODE | (scrambled ? 0 : F_PLAIN);
			for (int i = 1; i < nb; i++) { int o2 = romoff((pc + i) & 0xFFFF); if (o2 >= 0) cdl[o2] |= F_OPERAND; }
		}
		char *at = strstr(rest, "@ "); int eff = -1, indexed = 0;
		if (at && at < A && ishex(at + 2, 4)) { eff = hx(at + 2, 4); indexed = 1; }
		else if (rest[0] == '$' && nb == 3 && ishex(rest + 1, 4)) eff = hx(rest + 1, 4);
		if (vramlog) {
			if (mn[0] == 'L' && mn[1] == 'D')
			{
				int ro = eff >= 0x8000 ? romoff(eff) : -1;   /* R only for the stored nametables */
				lastsrc = ro >= 0x0A000 && ro < 0x0C400 ? 'R' :
				          (eff >= 0x0300 && eff < 0x0400) ? qorigin[eff & 0xFF] : 'C';
			}
			else if (!strncmp(mn, "PLA", 3) || !strncmp(mn, "ADC", 3) || !strncmp(mn, "SBC", 3) ||
			         !strncmp(mn, "AND", 3) || !strncmp(mn, "ORA", 3) || !strncmp(mn, "EOR", 3) ||
			         ((!strncmp(mn, "ASL", 3) || !strncmp(mn, "LSR", 3) || !strncmp(mn, "ROL", 3) ||
			           !strncmp(mn, "ROR", 3)) && rest[0] == 'A') ||
			         !strncmp(mn, "INX", 3) || !strncmp(mn, "INY", 3) || !strncmp(mn, "DEX", 3) || !strncmp(mn, "DEY", 3))
				lastsrc = 'C';
			if (mn[0] == 'S' && mn[1] == 'T' && eff >= 0x0300 && eff < 0x0400) qorigin[eff & 0xFF] = lastsrc;
		}
		int isjmp = !strncmp(mn, "JSR", 3) || !strncmp(mn, "JMP", 3);
		int isbr = mn[0] == 'B' && strncmp(mn, "BIT", 3) && strncmp(mn, "BRK", 3);
		if (isjmp || isbr) {
			if (rest[0] == '$' && ishex(rest + 1, 4)) { int t = hx(rest + 1, 4), ot = romoff(t); if (ot >= 0) { cdl[ot] |= F_CALL; if (o >= 0 && nb == 3 && !xref[o]) xref[o] = ot + 1; } }
			else if (rest[0] == '(' && rest[1] == '$') {
				char *eq = strstr(rest, ") = ");
				if (eq && ishex(eq + 4, 4)) { int t = hx(eq + 4, 4), ot = romoff(t); if (ot >= 0) cdl[ot] |= F_INDIRECT | F_CALL; addind(pc, t); }
			}
			continue;
		}
		if (eff < 0) continue;
		if (!strncmp(mn, "ST", 2) || !strncmp(mn, "SAX", 3)) {
			int v = mn[0] == 'S' && mn[1] == 'A' ? ra & rx : mn[2] == 'A' ? ra : mn[2] == 'X' ? rx : ry;
			if (eff == 0x4034) { dmamid = v & 0xF0; int sh = (v >> 1) & 7; dmalen = 1 << (sh ? sh : 8); }
			else if (eff == 0x4014) {
				int base = (v << 8) | (dmalen < 256 ? dmamid : 0);
				for (int i = 0; i < dmalen; i++) { int od = romoff((base + i) & 0xFFFF); if (od >= 0) cdl[od] |= F_DMA; }
			}
			wr(eff, v);
			if (eff == 0x2016) last2016 = v;
			if (vramlog && eff == 0x2007) {
				char *vr = strstr(A, "VRAM:");
				if (vr && ishex(vr + 5, 4)) {
					int va = hx(vr + 5, 4) & 0x3FFF;
					if (va >= 0x2000 && va < 0x3000 && (va & 0x3FF) < 0x3C0)
						fprintf(wf, "VRAMW %02X %04X %02X %c\n", last2016 & 0xFF, va, v, lastsrc);
				}
			}
		} else if (eff >= 0x8000) {
			if (o >= 0 && nb == 3 && !xref[o] && rest[0] == '$' && ishex(rest + 1, 4)) { int ob = romoff(hx(rest + 1, 4)); if (ob >= 0) xref[o] = ob + 1; }
			int od = romoff(eff); if (od >= 0) { cdl[od] |= F_DATA | (indexed ? F_INDEXED : 0); readw[od >> 13][(eff - 0x8000) >> 13]++; }
		}
	}
	if (wf) fclose(wf);
	snprintf(path, sizeof path, "%s.cdl", argv[1]); FILE *f = fopen(path, "wb"); fwrite(cdl, 1, ROMSZ, f); fclose(f);
	snprintf(path, sizeof path, "%s.idx", argv[1]); f = fopen(path, "w");
	for (int bk = 0; bk < 16; bk++) for (int w = 0; w < 4; w++) if (win[bk][w]) fprintf(f, "WIN %X %X\n", bk, 0x8000 + w * 0x2000);
	for (int bk = 0; bk < 16; bk++) for (int w = 0; w < 4; w++) {
		if (execw[bk][w]) fprintf(f, "EXEC %X %lX\n", bk << 4 | w, execw[bk][w]);
		if (readw[bk][w]) fprintf(f, "READ %X %lX\n", bk << 4 | w, readw[bk][w]);
	}
	for (int i = 0; i < nind; i++) fprintf(f, "IND %X %X\n", indpairs[i][0], indpairs[i][1]);
	for (int i = 0; i < ROMSZ; i++) if (xref[i]) fprintf(f, "XREF %X %X\n", i, xref[i] - 1);
	fclose(f);
	long code = 0, data = 0; for (int i = 0; i < ROMSZ; i++) { if (cdl[i] & 3) code++; else if (cdl[i] & 4) data++; }
	fprintf(stderr, "%ld lines; code bytes %ld, data bytes %ld\n", n, code, data);
	return 0;
}

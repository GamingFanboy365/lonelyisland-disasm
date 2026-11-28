#!/usr/bin/env python3
"""Print a savestate's OneBus banking registers as trace_cdl --regs syntax."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vtstate import State
st = State(sys.argv[1])
regs = [0x4100, 0x4105, 0x4107, 0x4108, 0x4109, 0x410A, 0x410B]
print(','.join('%X=%02X' % (a, st.r41[a & 0xFF]) for a in regs))

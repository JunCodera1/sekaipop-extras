"""Feed made-up touches to the swipe recogniser."""
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
loader = importlib.machinery.SourceFileLoader("swipe", sys.argv[1])
mod = importlib.util.module_from_spec(importlib.util.spec_from_loader("swipe", loader)); loader.exec_module(mod)

def swipe(dx, dy, fingers=3, steps=40):
    """Move the fingers dx, dy mm (10 units per mm) and collect what was recognised."""
    s = mod.Swipe(10, 10); got = []
    for step in range(steps + 1):
        for f in range(fingers):
            s.feed(3, 0x2f, f)
            if step == 0: s.feed(3, 0x39, f)
            s.feed(3, 0x35, 300 + 200 * f + round(dx * 10 * step / steps))
            s.feed(3, 0x36, 500 + round(dy * 10 * step / steps))
        got.append(s.feed(0, 0, 0))
    return [g for g in got if g]

for want, args in [(["left"], (-30, 2)), (["right"], (30, -2)), (["up"], (1, -30)), (["down"], (0, 30)),
                   ([], (5, 3)), ([], (-30, 0, 2)), ([], (-30, 0, 4)), (["left", "left"], (-80, 0)), (["up"], (0, -90))]:
    got = swipe(*args)
    assert got == want, (args, got, want)

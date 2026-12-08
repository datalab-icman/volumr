# Reference text of doubles for tests/testthat/test-manifest.R. Python's repr()
# of a float is the shortest decimal text that reads back as the same double,
# switching to exponent form below 1e-4 and from 1e16 on, which is the form the
# manifest uses. Each double is given by its 64 bits in big-endian hexadecimal,
# so that no decimal reader is involved in the test.
#
# Usage (called by data-raw/json_number_reference.R):
#   python3 data-raw/json_number_reference.py SEEDED_BITS OUTPUT_TSV

import math
import random
import struct
import sys

seeded_file, out_file = sys.argv[1], sys.argv[2]


def bits(x):
    return struct.pack(">d", x).hex()


def from_bits(h):
    return struct.unpack(">d", bytes.fromhex(h))[0]


rows = []


def add(x, kind):
    if math.isfinite(x) and x != 0.0:
        rows.append((bits(x), repr(x), kind))


# the doubles of the round-trip test, drawn by R with set.seed(4)
with open(seeded_file) as f:
    for line in f:
        add(from_bits(line.strip()), "seeded")

# literals of the formatting test
for x in [-6.0, 250.0, 12.5, 36.29166793823242, 0.27051437096206454,
          1e-5, 1e-4, 1e15, 1e16]:
    add(x, "literal")

# every power of two, where the gap below a double is half the gap above it
for k in range(-1074, 1024):
    add(math.ldexp(1.0, k), "pow2")
for k in range(-1074, 1024, 13):
    p = math.ldexp(1.0, k)
    add(math.nextafter(p, 0.0), "pow2_below")
    add(math.nextafter(p, math.inf), "pow2_above")

# every power of ten, and the neighbours of the moderate ones
for k in range(-323, 309):
    add(float("1e%d" % k), "pow10")
for k in range(-30, 31):
    p = float("1e%d" % k)
    add(math.nextafter(p, 0.0), "pow10_below")
    add(math.nextafter(p, math.inf), "pow10_above")

# the edges of the fixed form, and the extremes of the format
for x in [9.999999999999999e-05, 0.00010000000000000002, 1e-05,
          9.999999999999999e+15, 999999999999999.9, 1234567890123456.8,
          5e-324, 1e-323, 2.225073858507201e-308, 2.2250738585072014e-308,
          1.7976931348623157e+308, 0.1, 0.2, 0.3, 1 / 3, 2 / 3, math.pi, math.e]:
    add(x, "edge")

rng = random.Random(20261207)

# short decimals: text of 1 to 17 digits at exponents of either form
for _ in range(400):
    nd = rng.randint(1, 17)
    m = rng.randrange(10 ** (nd - 1), 10 ** nd)
    e = rng.randint(-30, 30)
    s = rng.choice([1.0, -1.0])
    add(s * float("%de%d" % (m, e)), "decimal")

# random bit patterns over the whole range of exponents
while sum(1 for r in rows if r[2] == "random_bits") < 400:
    x = from_bits("%016x" % rng.getrandbits(64))
    add(x, "random_bits")

with open(out_file, "w") as f:
    f.write("bits\ttext\tkind\n")
    for r in rows:
        f.write("\t".join(r) + "\n")
print(len(rows), "rows written to", out_file)

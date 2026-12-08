// Digits of a double for the manifest. The manifest writes a double with the
// fewest significant digits that read back as the same double when the text is
// rounded to the nearest double, ties to the even mantissa. That test is made
// here in exact integer arithmetic, so the digits are the same on every
// platform. No floating-point reader decides it: as.numeric() accumulates the
// digits in long double, which is no wider than double on macOS arm64 and in
// the noLD build, and the C library strtod() on Windows returned a power of two
// for decimal texts that round to the double below it.
//
// The double x is M 2^E with M and E integers. A decimal text reads back as x
// when it lies strictly between the midpoints from x to the doubles on either
// side, or on one of the two midpoints when M is even. Scaled by 4, the
// midpoints are (4M - 2) 2^(E-2) and (4M + 2) 2^(E-2). At a power of two above
// the smallest normal double the double below is nearer by half, so the lower
// midpoint is (4M - 1) 2^(E-2). For each count n of significant digits, the
// candidate is the n-digit text nearest to x, ties to the even last digit. When
// that text falls outside the interval, the n-digit text on the other side of x
// is tried. The first n that gives a text inside the interval gives the result;
// n = 17 always does.
#include <Rcpp.h>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <string>
#include <vector>

namespace {

// A non-negative integer in base 2^32, least significant limb first, with no
// zero limb at the top; zero is the empty vector.
typedef std::vector<std::uint32_t> Big;

void trim(Big& a) {
  while (!a.empty() && a.back() == 0) a.pop_back();
}

Big from_u64(std::uint64_t v) {
  Big a;
  while (v != 0) {
    a.push_back(static_cast<std::uint32_t>(v));
    v >>= 32;
  }
  return a;
}

// a = a m, for 0 < m < 2^32.
void mul_small(Big& a, std::uint32_t m) {
  std::uint64_t carry = 0;
  for (std::size_t i = 0; i < a.size(); ++i) {
    const std::uint64_t t = static_cast<std::uint64_t>(a[i]) * m + carry;
    a[i] = static_cast<std::uint32_t>(t);
    carry = t >> 32;
  }
  if (carry != 0) a.push_back(static_cast<std::uint32_t>(carry));
}

// a = a 10^n, for n >= 0.
void mul_pow10(Big& a, int n) {
  static const std::uint32_t p10[9] = {1u, 10u, 100u, 1000u, 10000u, 100000u,
                                       1000000u, 10000000u, 100000000u};
  for (; n >= 9; n -= 9) mul_small(a, 1000000000u);
  if (n > 0) mul_small(a, p10[n]);
}

// a = a 2^n, for n >= 0.
void shift_left(Big& a, int n) {
  if (a.empty() || n == 0) return;
  const int r = n % 32;
  if (r != 0) {
    std::uint32_t carry = 0;
    for (std::size_t i = 0; i < a.size(); ++i) {
      const std::uint32_t next = a[i] >> (32 - r);
      a[i] = (a[i] << r) | carry;
      carry = next;
    }
    if (carry != 0) a.push_back(carry);
  }
  a.insert(a.begin(), static_cast<std::size_t>(n / 32), 0u);
}

// The sign of a - b.
int cmp(const Big& a, const Big& b) {
  if (a.size() != b.size()) return a.size() < b.size() ? -1 : 1;
  for (std::size_t i = a.size(); i-- > 0;)
    if (a[i] != b[i]) return a[i] < b[i] ? -1 : 1;
  return 0;
}

// a = a - b, for a >= b.
void sub(Big& a, const Big& b) {
  std::int64_t borrow = 0;
  for (std::size_t i = 0; i < a.size(); ++i) {
    std::int64_t t = static_cast<std::int64_t>(a[i]) - borrow -
                     (i < b.size() ? static_cast<std::int64_t>(b[i]) : 0);
    borrow = t < 0 ? 1 : 0;
    if (t < 0) t += static_cast<std::int64_t>(1) << 32;
    a[i] = static_cast<std::uint32_t>(t);
  }
  trim(a);
}

Big mul(const Big& a, const Big& b) {
  if (a.empty() || b.empty()) return Big();
  Big r(a.size() + b.size(), 0u);
  for (std::size_t i = 0; i < a.size(); ++i) {
    std::uint64_t carry = 0;
    for (std::size_t j = 0; j < b.size(); ++j) {
      const std::uint64_t t = static_cast<std::uint64_t>(a[i]) * b[j] +
                              r[i + j] + carry;
      r[i + j] = static_cast<std::uint32_t>(t);
      carry = t >> 32;
    }
    r[i + b.size()] = static_cast<std::uint32_t>(carry);
  }
  trim(r);
  return r;
}

}  // namespace

//' Shortest decimal text of a double, in exponent form
//'
//' @param x A finite, non-zero double.
//' @return The text of x with the fewest significant digits that rounds back to
//'   x, as a mantissa with one digit before the point and no trailing zero,
//'   then "e", a sign and at least two exponent digits, such as
//'   "-9.5367431640625e-07" or "1e+16".
//' @noRd
// [[Rcpp::export]]
std::string shortest_e_text(double x) {
  if (!std::isfinite(x) || x == 0) Rcpp::stop("x must be finite and non-zero");
  std::uint64_t bits;
  std::memcpy(&bits, &x, sizeof bits);
  const bool negative = (bits >> 63) != 0;
  const int biased = static_cast<int>((bits >> 52) & 0x7ff);
  const std::uint64_t fraction = bits & ((static_cast<std::uint64_t>(1) << 52) - 1);
  std::uint64_t M;
  int E;
  if (biased == 0) {
    M = fraction;
    E = -1074;
  } else {
    M = fraction | (static_cast<std::uint64_t>(1) << 52);
    E = biased - 1075;
  }
  const bool inclusive = (M % 2) == 0;
  const bool narrow_below = fraction == 0 && biased > 1;

  // x, its upper midpoint and its lower midpoint are V / S, U / S and L / S
  Big V = from_u64(4 * M);
  Big U = from_u64(4 * M + 2);
  Big L = from_u64(narrow_below ? 4 * M - 1 : 4 * M - 2);
  Big S = from_u64(1);
  if (E - 2 >= 0) {
    shift_left(V, E - 2);
    shift_left(U, E - 2);
    shift_left(L, E - 2);
  } else {
    shift_left(S, 2 - E);
  }

  // k is the decimal exponent of x, 10^k <= |x| < 10^(k + 1). log10() gives a
  // first guess and the exact comparisons correct it.
  int k = static_cast<int>(std::floor(std::log10(std::fabs(x))));
  auto sign_minus_pow10 = [&](int j) {  // the sign of |x| - 10^j
    Big a = V, b = S;
    if (j >= 0) mul_pow10(b, j); else mul_pow10(a, -j);
    return cmp(a, b);
  };
  while (sign_minus_pow10(k) < 0) --k;
  while (sign_minus_pow10(k + 1) >= 0) ++k;

  // scale so that 1 <= V / S < 10
  if (k >= 0) {
    mul_pow10(S, k);
  } else {
    mul_pow10(V, -k);
    mul_pow10(U, -k);
    mul_pow10(L, -k);
  }

  // the first 18 significant digits of |x|, and whether any digit after the
  // digit at position i is non-zero
  int digit[18];
  Big R = V;
  for (int i = 0; i < 18; ++i) {
    int q = 0;
    while (cmp(R, S) >= 0) {
      sub(R, S);
      ++q;
    }
    digit[i] = q;
    mul_small(R, 10u);
  }
  bool tail[18];
  tail[17] = !R.empty();
  for (int i = 16; i >= 0; --i) tail[i] = digit[i + 1] != 0 || tail[i + 1];

  // a candidate C stands for C 10^(k - n + 1); it is inside the interval when
  // L 10^(n - 1) < C S < U 10^(n - 1), with equality allowed when M is even.
  // side is -1 when C lies below the interval and +1 when above.
  Big Un = U, Ln = L;
  auto inside = [&](std::uint64_t C, int& side) {
    const Big cs = mul(from_u64(C), S);
    const int cu = cmp(cs, Un), cl = cmp(cs, Ln);
    side = 0;
    if (cu > 0 || (cu == 0 && !inclusive)) side = 1;
    else if (cl < 0 || (cl == 0 && !inclusive)) side = -1;
    return side == 0;
  };

  std::uint64_t T = 0;
  for (int n = 1; n <= 17; ++n) {
    if (n > 1) {
      mul_small(Un, 10u);
      mul_small(Ln, 10u);
    }
    T = 10 * T + static_cast<std::uint64_t>(digit[n - 1]);
    // the n-digit text nearest to x, ties to the even last digit
    const int next = digit[n];
    std::uint64_t C = T;
    if (next > 5 || (next == 5 && (tail[n] || (T % 2) == 1))) ++C;
    int side;
    bool ok = inside(C, side);
    if (!ok) {
      C = side < 0 ? C + 1 : C - 1;
      int side2;
      ok = inside(C, side2);
    }
    if (!ok) continue;

    std::string s = std::to_string(C);
    const int e = k - n + static_cast<int>(s.size());
    while (s.size() > 1 && s.back() == '0') s.pop_back();
    std::string out = negative ? "-" : "";
    out += s[0];
    if (s.size() > 1) out += "." + s.substr(1);
    std::string ex = std::to_string(e < 0 ? -e : e);
    if (ex.size() < 2) ex = "0" + ex;
    return out + (e < 0 ? "e-" : "e+") + ex;
  }
  Rcpp::stop("no text of 17 significant digits reads back as x");
  return std::string();
}

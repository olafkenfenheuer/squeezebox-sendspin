// Frequenzweiche der Squeezebox Radio: links haengt der Hochtoener, rechts der Tieftoener.
// Ohne sie bekaeme der Hochtoener den linken und der Tieftoener den rechten Kanal in voller Breite.
// Reihenfolge, Koeffizienten (Q30, 44,1 kHz) und Begrenzung wie im ALSA-Plugin "babydsp" der Originalsoftware.
#pragma once
#include <algorithm>
#include <cstddef>
#include <cstdint>

namespace sendspin {

class Weiche {
public:
    // in: links/rechts, out: Hochtoener/Tieftoener; in == out ist erlaubt
    void process(const int16_t* in, int16_t* out, size_t frames) {
        for (size_t i = 0; i < frames; i++) {
            int32_t x = (int32_t(in[2 * i]) + in[2 * i + 1]) * 256 + 64;
            x = praesenz1_.step(x);
            x = praesenz2_.step(x);
            x = bass1_.step(x);
            x = bass2_.step(x);
            out[2 * i] = begrenzt(hoch_.step(x));
            out[2 * i + 1] = begrenzt(tief_.step(x));
        }
    }
    void reset() { *this = Weiche(); }

private:
    struct Biquad {
        int32_t b0, b1, b2, a1, a2;
        int32_t x1 = 0, x2 = 0, y1 = 0, y2 = 0;
        int32_t step(int32_t x) {
            int64_t s = int64_t(1) << 29;
            s += int64_t(b0) * x;
            s += int64_t(b1) * x1;
            s += int64_t(b2) * x2;
            s += int64_t(a1) * y1;
            s += int64_t(a2) * y2;
            const int32_t y = int32_t(s >> 30);
            x2 = x1; x1 = x; y2 = y1; y1 = y;
            return y;
        }
    };
    static int16_t begrenzt(int32_t v) { return int16_t(std::clamp(v >> 8, -0x4844, 0x4844)); }  // schont die Lautsprecher

    Biquad praesenz1_{1009767855, -1424545963, 791013492, 1424545963, -727039523};
    Biquad praesenz2_{1175744322, -387744644, 622949156, 387744644, -724951654};
    Biquad bass1_{1075078144, -2130062720, 1055350016, 2130176256, -1056572800};
    Biquad bass2_{1065122560, -2130245248, 1065122560, 2130176000, -1056572544};
    Biquad hoch_{-821234486, 1642468972, -821234486, 1608671439, -602524681};
    Biquad tief_{16898766, 33797533, 16898766, 1608671439, -602524681};
};

}  // namespace sendspin

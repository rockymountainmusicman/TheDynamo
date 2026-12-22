// TheDynamo engine checks: every style runs clean and compresses (or gates, or shapes) as it should
#include "dsp/DynamoEngine.h"
#include <cstdio>
#include <vector>

static int fails = 0;
#define CHECK(c, ...) do { if (! (c)) { std::printf ("FAIL: "); std::printf (__VA_ARGS__); std::printf ("\n"); ++fails; } } while (0)

using namespace dynamo;

// a sine at amp for secs through p; returns the output peak over the last quarter
static float run (Processor& p, float amp, double secs, std::vector<float>* keep = nullptr, double freq = 220)
{
    const int n = (int) (48000 * secs);
    std::vector<float> l ((size_t) n), r ((size_t) n);
    for (int i = 0; i < n; ++i) l[(size_t) i] = r[(size_t) i] = amp * (float) std::sin (i * 2 * 3.14159265 * freq / 48000);
    for (int i = 0; i < n; i += 256) p.process (l.data() + i, r.data() + i, std::min (256, n - i));
    float pk = 0;
    for (int i = n * 3 / 4; i < n; ++i) pk = std::max (pk, std::abs (l[(size_t) i]));
    for (auto x : l) if (! std::isfinite (x)) { pk = -1; break; }
    if (keep != nullptr) *keep = l;
    return pk;
}

int main()
{
    for (int s = 0; s < kStyles; ++s)
    {
        Processor p; p.loadStyleDefaults (s); p.prepare (48000);
        const auto& v = p.voice();
        const float quiet = run (p, 0.01f, 0.5);
        CHECK (quiet >= 0, "%s: finite output", v.name);
        if (v.engine == Engine::gate || v.engine == Engine::transient) continue;
        p.prepare (48000);
        const float loud = run (p, 0.9f, 1.0);
        CHECK (loud > 0 && loud < 0.9f * 0.9f, "%s: a loud signal is turned down (%.3f)", v.name, loud);
        CHECK (p.grDb.load() > 1.0f, "%s: gain reduction shows (%.1f dB)", v.name, p.grDb.load());
        CHECK (std::abs (quiet - 0.01f) < 0.004f, "%s: a quiet signal passes (%.4f)", v.name, quiet);
        p.mix = 0; p.prepare (48000);
        const float dry = run (p, 0.9f, 0.3);
        CHECK (std::abs (dry - 0.9f) < 1e-3f, "%s: mix 0 is the dry signal (%.4f)", v.name, dry);
    }

    {   // Makeup brings the level back up after the gain reduction: +6 dB doubles the compressed output, and a new
        // style starts at 0 dB
        Processor p; p.loadStyleDefaults (kSnapline); p.prepare (48000);
        const float flat = run (p, 0.9f, 1.0);
        p.prepare (48000); p.makeupDb = 6.0206f;
        const float made = run (p, 0.9f, 1.0);
        CHECK (std::abs (made / flat - 2.0f) < 0.02f, "makeup +6 dB doubles the output (%.3f vs %.3f)", made, flat);
        p.loadStyleDefaults (kGlowTube);
        CHECK (p.makeupDb.load() == 0.0f, "a new style starts with makeup at 0 dB");
    }

    {   // a FET limiter at 20:1 holds the level much tighter than at 4:1
        Processor p; p.loadStyleDefaults (9); p.prepare (48000);
        p.mode = 0; const float four = run (p, 0.9f, 1.0);
        p.prepare (48000); p.mode = 3; const float twenty = run (p, 0.9f, 1.0);
        CHECK (twenty < four * 0.85f, "20:1 is tighter than 4:1 (%.3f vs %.3f)", twenty, four);
    }
    {   // the gate: closed below the threshold by the range, open above it
        Processor p; p.loadStyleDefaults (21); p.prepare (48000);
        p.thresholdDb = -30; p.rangeDb = 40;
        const float below = run (p, 0.01f, 0.5);
        CHECK (below < 0.01f * 0.02f, "gate closes below the threshold (%.6f)", below);
        p.prepare (48000);
        const float above = run (p, 0.3f, 0.5);
        CHECK (std::abs (above - 0.3f) < 0.01f, "gate open above it (%.4f)", above);
        p.mode = 1; p.prepare (48000);
        const float ducked = run (p, 0.3f, 0.5);
        CHECK (ducked < 0.3f * 0.05f, "duck mode turns a loud signal down (%.4f)", ducked);
    }
    {   // the transient shaper: more attack makes the start of a hit louder, less sustain shortens its tail
        Processor p; p.loadStyleDefaults (22);
        auto hit = [&p] (float att, float sus, float& front, float& tail)
        {
            p.prepare (48000); p.attackAmt = att; p.sustainAmt = sus;
            const int n = 24000;
            std::vector<float> l (n), r (n);
            for (int i = 0; i < n; ++i) l[(size_t) i] = r[(size_t) i] = 0.5f * (float) std::exp (-i / 4000.0) * (float) std::sin (i * 2 * 3.14159265 * 120 / 48000);
            for (int i = 0; i < n; i += 256) p.process (l.data() + i, r.data() + i, std::min (256, n - i));
            front = 0; tail = 0;
            for (int i = 0; i < 1500; ++i) front = std::max (front, std::abs (l[(size_t) i]));
            for (int i = 12000; i < 14000; ++i) tail = std::max (tail, std::abs (r[(size_t) i]));
        };
        float f0, t0, f1, t1, f2, t2;
        hit (0, 0, f0, t0); hit (1, 0, f1, t1); hit (0, -1, f2, t2);
        CHECK (f1 > f0 * 1.15f, "attack + lifts the hit (%.3f vs %.3f)", f1, f0);
        CHECK (t2 < t0 * 0.8f, "sustain - shortens the tail (%.4f vs %.4f)", t2, t0);
    }
    {   // the optical release is slower than a FET's fast release
        auto recovery = [] (int style)
        {
            Processor p; p.loadStyleDefaults (style); p.prepare (48000); p.releaseMs = 100;
            run (p, 0.9f, 1.0);
            run (p, 0.05f, 0.3);
            return p.grDb.load();
        };
        const float opto = recovery (7), fet = recovery (9);
        CHECK (opto > fet + 0.5f, "the opto is still holding after 300 ms (%.2f dB vs %.2f dB)", opto, fet);
    }
    std::printf (fails == 0 ? "EngineTest passed\n" : "EngineTest: %d failures\n", fails);
    return fails == 0 ? 0 : 1;
}

import Foundation
import AVFoundation
import os

// Optional mechanical-keyboard sounds — macOS port of shared/KeySound.hpp (Windows / Linux).
// Keep the synthesis recipe in sync with that header.

/// Persisted as an Int ("KuroCat.KeySoundProfile"); keep the raw values stable.
enum KeySoundProfile: Int, CaseIterable {
    case off = 0, linear, tactile, clicky, mahjong

    var sampleSubdirectory: String? {
        switch self {
        case .off:     return nil
        case .linear:  return "Sounds/keys/linear"
        case .tactile: return "Sounds/keys/tactile"
        case .clicky:  return "Sounds/keys/clicky"
        case .mahjong: return "Sounds/keys/mahjong"
        }
    }
}

/// Persisted as an Int ("KuroCat.PurrMode"); keep the raw values stable.
enum PurrMode: Int, CaseIterable {
    case off = 0, petOrSleep = 1, always = 2
}

private struct KeySoundRng {
    var state: UInt32
    init(_ seed: UInt32) { state = seed &* 2654435761 &+ 1 }
    mutating func uniform() -> Float {
        state = state &* 1664525 &+ 1013904223
        return Float((state >> 8) & 0xFFFFFF) / Float(0xFFFFFF)
    }
    mutating func bipolar() -> Float { uniform() * 2 - 1 }
}

/// Damped modal resonance oscillator with smooth attack:
///   y(t) = amp * (1 - exp(-t / attack)) * exp(-t / tau) * sin(2*pi*freq*t)
private struct KeySoundMode {
    let at, freq, amp, tau, attack: Float
    init(_ at: Float, _ freq: Float, _ amp: Float, _ tau: Float, _ attack: Float) {
        self.at = at; self.freq = freq; self.amp = amp; self.tau = tau; self.attack = attack
    }
}

/// Short band-limited impact micro-transient (0.3-0.8 ms, not full-tail white noise).
private struct KeySoundImpact {
    let at, amp, lowHz, highHz, tau: Float
    init(_ at: Float, _ amp: Float, _ lowHz: Float, _ highHz: Float, _ tau: Float) {
        self.at = at; self.amp = amp; self.lowHz = lowHz; self.highHz = highHz; self.tau = tau
    }
}

enum KeySoundSynth {
    static let sampleRate = 48000

    private static func addMode(_ out: inout [Float], _ m: KeySoundMode) {
        guard m.amp > 0, m.freq > 0, m.tau > 0 else { return }
        let sr = Float(sampleRate)
        let start = Int(m.at * sr)
        guard start < out.count else { return }
        let invTau = 1 / m.tau
        let invAtk: Float = m.attack > 1e-6 ? (1 / m.attack) : 0
        let omega = 2 * Float.pi * m.freq
        for i in start..<out.count {
            let t = Float(i - start) / sr
            let decay = exp(-t * invTau)
            if decay < 1e-4 { break }
            let atk: Float = invAtk > 0 ? (1 - exp(-t * invAtk)) : 1
            out[i] += m.amp * atk * decay * sin(omega * t)
        }
    }

    private static func addImpact(_ out: inout [Float], _ imp: KeySoundImpact, _ rng: inout KeySoundRng) {
        guard imp.amp > 0, imp.tau > 0 else { return }
        let sr = Float(sampleRate)
        let start = Int(imp.at * sr)
        guard start < out.count else { return }
        let aLow = 1 - exp(-2 * Float.pi * imp.lowHz / sr)
        let aHigh: Float = imp.highHz > 0 ? (1 - exp(-2 * Float.pi * imp.highHz / sr)) : 0
        let invTau = 1 / imp.tau
        var lp: Float = 0
        var hpState: Float = 0
        for i in start..<out.count {
            let t = Float(i - start) / sr
            let env = exp(-t * invTau)
            if env < 1e-4 { break }
            lp += aLow * (rng.bipolar() - lp)
            var x = lp
            if aHigh > 0 {
                hpState += aHigh * (x - hpState)
                x -= hpState
            }
            out[i] += imp.amp * env * x
        }
    }

    /// One press (down) or release (up) clip using damped modal cavity synthesis and
    /// ceiling-only gain (no upward peak normalization that would boost noise floor).
    /// `wide` = space / enter / shift / backspace / caps lock.
    static func synthesize(_ profile: KeySoundProfile, down: Bool, wide: Bool, seed: UInt32) -> [Float] {
        if profile == .off { return [] }
        let rngSeed = seed &* 4 &+ (down ? 0 : 1) &+ (wide ? 2 : 0) &+ UInt32(profile.rawValue) &* 977
        var rng = KeySoundRng(rngSeed)
        let pitchJitter: Float = (profile == .mahjong) ? 0.028 : 0.035
        let pitch = (1 + pitchJitter * rng.bipolar()) * (wide ? 0.88 : 1.0)
        let level = (1 + 0.06 * rng.bipolar()) * (wide ? 0.95 : 1.0)
        let duration: Float = down ? (wide ? 0.085 : 0.075) : (wide ? 0.065 : 0.055)
        var out = [Float](repeating: 0, count: Int(duration * Float(sampleRate)))

        let relAmp: Float = down ? 1.0 : 0.45
        let relFreq: Float = down ? 1.0 : 1.08
        let relTau: Float = down ? 1.0 : 0.55
        let fScale = pitch * relFreq

        var modes: [KeySoundMode] = []
        var impacts: [KeySoundImpact] = []

        switch profile {
        case .linear:   // muted, warm low-mid thud
            modes.append(KeySoundMode(0.000, 190 * fScale, 0.30 * relAmp, 0.018 * relTau, 0.00030))
            modes.append(KeySoundMode(0.000, 420 * fScale, 0.10 * relAmp, 0.009 * relTau, 0.00030))
            modes.append(KeySoundMode(0.000, 900 * fScale, 0.025 * relAmp, 0.003 * relTau, 0.00030))
            impacts.append(KeySoundImpact(0.000, 0.015 * (down ? 1.0 : 0.45), 1200 * pitch, 0, 0.0008 * relTau))
        case .tactile:  // distinct woody mid-frequency bump, then clean bottom-out
            if down {
                modes.append(KeySoundMode(0.000, 720 * fScale, 0.18, 0.005, 0.00015))
                modes.append(KeySoundMode(0.000, 1250 * fScale, 0.07, 0.003, 0.00015))
                impacts.append(KeySoundImpact(0.000, 0.020, 2600 * pitch, 500, 0.0006))
                modes.append(KeySoundMode(0.006, 310 * fScale, 0.24, 0.012, 0.00020))
                modes.append(KeySoundMode(0.006, 950 * fScale, 0.09, 0.006, 0.00020))
                impacts.append(KeySoundImpact(0.006, 0.012, 1800 * pitch, 200, 0.0005))
            } else {
                modes.append(KeySoundMode(0.000, 310 * fScale, 0.24 * relAmp, 0.012 * relTau, 0.00020))
                modes.append(KeySoundMode(0.000, 780 * fScale, 0.12 * relAmp, 0.005 * relTau, 0.00018))
                impacts.append(KeySoundImpact(0.000, 0.009, 2200 * pitch, 400, 0.0005))
            }
        case .clicky:   // crisp metallic click modes, no harsh 9 kHz broadband hiss
            if down {
                modes.append(KeySoundMode(0.000, 2900 * fScale, 0.22, 0.0020, 0.00008))
                modes.append(KeySoundMode(0.000, 4700 * fScale, 0.11, 0.0012, 0.00008))
                impacts.append(KeySoundImpact(0.000, 0.028, 6500 * pitch, 1800, 0.0004))
                modes.append(KeySoundMode(0.008, 260 * fScale, 0.24, 0.010, 0.00018))
                modes.append(KeySoundMode(0.008, 760 * fScale, 0.08, 0.004, 0.00018))
                impacts.append(KeySoundImpact(0.008, 0.014, 2200 * pitch, 0, 0.0005))
            } else {
                modes.append(KeySoundMode(0.000, 2900 * fScale, 0.22 * relAmp, 0.0020 * relTau, 0.00008))
                modes.append(KeySoundMode(0.000, 4700 * fScale, 0.11 * relAmp, 0.0012 * relTau, 0.00008))
                modes.append(KeySoundMode(0.004, 260 * fScale, 0.18 * relAmp, 0.010 * relTau, 0.00018))
                impacts.append(KeySoundImpact(0.000, 0.012, 5800 * pitch, 1800, 0.00035))
            }
        case .mahjong:  // hollow resonant PBT/POM marbly tile clack, near-zero broadband noise
            let cavityShift = 1 + 0.04 * rng.bipolar()
            let mainHz = (780 * cavityShift) * fScale
            let warmHz = (320 * cavityShift) * fScale
            modes.append(KeySoundMode(0.000, mainHz, 0.28 * relAmp, 0.012 * relTau, 0.00015))
            modes.append(KeySoundMode(0.000, warmHz, 0.18 * relAmp, 0.018 * relTau, 0.00015))
            modes.append(KeySoundMode(0.000, 1450 * fScale, 0.055 * relAmp, 0.004 * relTau, 0.00015))
            impacts.append(KeySoundImpact(0.000, 0.0025 * (down ? 1.0 : 0.45), 2400 * pitch, 400, 0.0003))
        case .off:
            break
        }

        for m in modes { addMode(&out, m) }
        for imp in impacts { addImpact(&out, imp, &rng) }

        var rawPeak: Float = 1e-6
        for s in out { rawPeak = max(rawPeak, abs(s)) }
        let baseGain: Float = 0.95 * level
        let ceiling: Float = down ? 0.36 : 0.18
        let gain = baseGain * min(1, ceiling / max(1e-6, baseGain * rawPeak))
        // Short ~4 ms fade-out so clips never end on a click.
        let fade = min(out.count, sampleRate / 250)
        for i in 0..<out.count {
            var g = gain
            let left = out.count - i
            if left < fade { g *= Float(left) / Float(fade) }
            out[i] *= g
        }
        return out
    }

    /// Crisp mechanical mouse microswitch click (press down + lighter release rebound).
    /// `button`: 0 = left (crisp/bright), 1 = right (~17% lower pitch), other = middle/side (deeper).
    static func synthesizeMouseClick(button: Int, down: Bool, seed: UInt32) -> [Float] {
        let bucket = (button == 0) ? 0 : (button == 1 ? 1 : 2)
        let rngSeed = seed &* 17 &+ (down ? 0 : 1) &+ UInt32(bucket) &* 1301 &+ 0x4D4F5553
        var rng = KeySoundRng(rngSeed)

        let buttonPitch: Float
        let bodyScale: Float
        let tauScale: Float
        switch bucket {
        case 0:  // Left button: crisp, snappy Omron-style microswitch
            buttonPitch = 1.00
            bodyScale = 1.00
            tauScale = 1.00
        case 1:  // Right button: ~17% lower pitch, slightly fuller shell resonance
            buttonPitch = 0.83
            bodyScale = 1.08
            tauScale = 1.08
        default: // Middle / side button: deeper, slightly heavier actuation
            buttonPitch = 0.72
            bodyScale = 1.22
            tauScale = 1.15
        }

        // Slight ±3% pitch jitter + ±5% level variation to avoid robotic repetition
        let pitch = (1 + 0.03 * rng.bipolar()) * buttonPitch
        let level = 1 + 0.05 * rng.bipolar()
        let duration: Float = down ? 0.034 : 0.026
        var out = [Float](repeating: 0, count: Int(duration * Float(sampleRate)))

        let relFreq: Float = down ? 1.0 : 1.06
        let fScale = pitch * relFreq

        var modes: [KeySoundMode] = []
        var impacts: [KeySoundImpact] = []

        if down {
            // Stage 1 (0 ms): crisp leaf-spring snap transient
            modes.append(KeySoundMode(0.0000, 3250 * fScale, 0.28, 0.0018 * tauScale, 0.00005))
            modes.append(KeySoundMode(0.0000, 5150 * fScale, 0.14, 0.0011 * tauScale, 0.00004))
            impacts.append(KeySoundImpact(0.0000, 0.032, 6200 * pitch, 2200 * buttonPitch, 0.00030))

            // Stage 2 (2.2 ms): microswitch contact bottom-out + light mouse-shell cavity resonance
            modes.append(KeySoundMode(0.0022, 1580 * fScale, 0.16 * bodyScale, 0.0032 * tauScale, 0.00009))
            modes.append(KeySoundMode(0.0022, 540 * fScale, 0.14 * bodyScale, 0.0055 * tauScale, 0.00014))
            impacts.append(KeySoundImpact(0.0022, 0.014, 3000 * pitch, 700 * buttonPitch, 0.00035))
        } else {
            // Release: shorter, lighter rebound snap (~0.55x amplitude of press)
            modes.append(KeySoundMode(0.0000, 3250 * fScale, 0.18, 0.0014 * tauScale, 0.00005))
            modes.append(KeySoundMode(0.0000, 5150 * fScale, 0.08, 0.0009 * tauScale, 0.00004))
            modes.append(KeySoundMode(0.0012, 620 * fScale, 0.09 * bodyScale, 0.0038 * tauScale, 0.00012))
            impacts.append(KeySoundImpact(0.0000, 0.015, 5600 * pitch, 2000 * buttonPitch, 0.00025))
        }

        for m in modes { addMode(&out, m) }
        for imp in impacts { addImpact(&out, imp, &rng) }

        var rawPeak: Float = 1e-6
        for s in out { rawPeak = max(rawPeak, abs(s)) }
        let baseGain: Float = 0.95 * level
        // Balanced against mechanical keyboard clips (0.36 down / 0.18 up); release ~0.55x of press.
        let ceiling: Float = down ? 0.34 : 0.19
        let gain = baseGain * min(1, ceiling / max(1e-6, baseGain * rawPeak))

        // ~3 ms fade-out so clips never end on a pop.
        let fade = min(out.count, sampleRate * 3 / 1000)
        for i in 0..<out.count {
            var g = gain
            let left = out.count - i
            if left < fade { g *= Float(left) / Float(fade) }
            out[i] *= g
        }
        return out
    }

    /// Gentle ~350 ms dual-tone wind-chime (C6 -> G6 warm fifth) with zero external audio assets.
    static func synthesizeChime() -> [Float] {
        let durationSec: Float = 0.35
        var out = [Float](repeating: 0, count: Int(durationSec * Float(sampleRate)))

        // Note 1 (0 ms): warm C6 chime + soft overtones
        addMode(&out, KeySoundMode(0.000, 1046.50, 0.24, 0.140, 0.0040))
        addMode(&out, KeySoundMode(0.000, 2093.00, 0.06, 0.075, 0.0030))
        addMode(&out, KeySoundMode(0.000, 3139.50, 0.02, 0.045, 0.0020))

        // Note 2 (115 ms): rising G6 fifth + subtle warm body resonance
        addMode(&out, KeySoundMode(0.115, 1567.98, 0.26, 0.155, 0.0040))
        addMode(&out, KeySoundMode(0.115, 3135.96, 0.065, 0.085, 0.0030))
        addMode(&out, KeySoundMode(0.115, 783.99,  0.050, 0.120, 0.0050))

        var rawPeak: Float = 1e-6
        for s in out { rawPeak = max(rawPeak, abs(s)) }
        let ceiling: Float = 0.42
        let gain = min(1.0, ceiling / rawPeak)
        let fade = min(out.count, sampleRate / 65) // ~15 ms tail fade
        for i in 0..<out.count {
            var g = gain
            let left = out.count - i
            if left < fade { g *= Float(left) / Float(fade) }
            out[i] *= g
        }
        return out
    }

    /// 极轻的换班出招轻音效（峰值 <= 0.25，短促柔和不吵人）。
    static func synthesizeSwapCue(style: SkinSwapStyle) -> [Float] {
        var rng = KeySoundRng(0x53574150 &+ UInt32(style.rawValue) &* 313)
        let durationSec: Float
        switch style {
        case .slap:     durationSec = 0.095
        case .headbutt: durationSec = 0.130
        case .ambush:   durationSec = 0.135
        case .squish:   durationSec = 0.140
        case .snatch:   durationSec = 0.105
        }
        var out = [Float](repeating: 0, count: Int(durationSec * Float(sampleRate)))

        switch style {
        case .slap:
            // 轻快软掌“啪”
            addMode(&out, KeySoundMode(0.000, 195, 0.20, 0.016, 0.0005))
            addMode(&out, KeySoundMode(0.000, 620, 0.11, 0.009, 0.0003))
            addImpact(&out, KeySoundImpact(0.000, 0.075, 2200, 480, 0.0045), &rng)
        case .headbutt:
            // 两小下软撞“咚-咚”
            addMode(&out, KeySoundMode(0.000, 145, 0.18, 0.022, 0.0008))
            addMode(&out, KeySoundMode(0.000, 340, 0.09, 0.011, 0.0005))
            addImpact(&out, KeySoundImpact(0.000, 0.035, 1100, 180, 0.003), &rng)
            addMode(&out, KeySoundMode(0.048, 165, 0.22, 0.024, 0.0007))
            addMode(&out, KeySoundMode(0.048, 410, 0.10, 0.012, 0.0005))
        case .ambush:
            // 轻盈“咻-咚”空降落声
            addImpact(&out, KeySoundImpact(0.000, 0.055, 3200, 900, 0.024), &rng)
            addMode(&out, KeySoundMode(0.026, 175, 0.22, 0.025, 0.0010))
            addMode(&out, KeySoundMode(0.026, 460, 0.08, 0.012, 0.0006))
        case .squish:
            // 圆滚滚“噗嗡”软弹挤压声
            addMode(&out, KeySoundMode(0.000, 118, 0.22, 0.038, 0.0035))
            addMode(&out, KeySoundMode(0.008, 235, 0.13, 0.028, 0.0040))
            addMode(&out, KeySoundMode(0.022, 310, 0.07, 0.022, 0.0040))
        case .snatch:
            // 灵巧“嗖-叮”快抢音
            addImpact(&out, KeySoundImpact(0.000, 0.045, 3600, 1100, 0.014), &rng)
            addMode(&out, KeySoundMode(0.012, 880,  0.14, 0.026, 0.0012))
            addMode(&out, KeySoundMode(0.036, 1318, 0.16, 0.036, 0.0012))
        }

        var rawPeak: Float = 1e-6
        for s in out { rawPeak = max(rawPeak, abs(s)) }
        let ceiling: Float = 0.24
        let gain = min(1.0, ceiling / rawPeak)
        let fade = min(out.count, sampleRate / 100) // ~10 ms 尾部淡出
        for i in 0..<out.count {
            var g = gain
            let left = out.count - i
            if left < fade { g *= Float(left) / Float(fade) }
            out[i] *= g
        }
        return out
    }

    /// Volume slider (0...100) to linear gain; perceptual curve so 50 is clearly "half".
    static func volumeGain(_ volume: Int) -> Float {
        let v = Float(max(0, min(100, volume))) / 100
        return v * v
    }

    /// Unified mood -> normalized purr intensity [0, 1] shared across platforms.
    /// Petting (fed by gradual `petPurrWarmup` in [0, 1]) or sleeping drives cozy purring;
    /// anger or dizziness always stops it.
    static func purrTargetLevel(mode: PurrMode, petIntensity: Float, sleepiness: Float,
                                lieIntensity: Float, angerIntensity: Float,
                                dizzyIntensity: Float, scruffDizzyIntensity: Float) -> Float {
        if mode == .off { return 0 }
        if angerIntensity > 0.08 || max(dizzyIntensity, scruffDizzyIntensity) > 0.08 {
            return 0
        }
        let u = max(0, min(1, petIntensity))
        let smooth = u * u * (3 - 2 * u)
        let pet = pow(smooth, 1.35)
        let sleep = max(max(0, min(1, (sleepiness - 0.50) / 0.40)) * 0.85,
                        max(0, min(1, lieIntensity)))
        let cozy = max(pet, sleep)
        if mode == .petOrSleep { return cozy }
        return 0.58 + 0.42 * cozy
    }
}

/// Continuous procedural cat purr generator (matching shared/KeySound.hpp PurrSynth).
private struct PurrSynth {
    private var rng = KeySoundRng(0x50555252)
    private var target: Float = 0
    private var gain: Float = 0
    private var env: Float = 0
    private var breathPhase: Float = 0.08
    private var purrPhase: Float = 0
    private var lfoPhase: Float = 0
    private var lp1: Float = 0
    private var lp2: Float = 0
    private var hp: Float = 0
    private var outHpX: Float = 0
    private var outHpY: Float = 0
    private var previewRemaining: Int = 0

    mutating func setState(targetLevel: Float, volumeGain: Float) {
        target = max(0, min(1, targetLevel))
        gain = max(0, volumeGain)
        if gain <= 1e-5 { previewRemaining = 0 }
    }

    mutating func triggerPreview(volumeGain: Float) {
        gain = max(0, volumeGain)
        if gain > 1e-5 { previewRemaining = KeySoundSynth.sampleRate * 18 / 10 }
        else { previewRemaining = 0 }
    }

    var isActive: Bool {
        let wantOutput = (target * gain > 1e-5) || (previewRemaining > 0 && gain > 1e-5)
        return wantOutput || env > 1e-4
    }

    mutating func renderAdd(into out: UnsafeMutablePointer<Float>, frames: Int) -> Bool {
        if !isActive {
            return false
        }
        let pi = Float.pi
        let twoPi = Float.pi * 2
        let sr = Float(KeySoundSynth.sampleRate)
        let previewAttack = 1 / (0.28 * sr)
        let previewRelease = 1 / (0.22 * sr)
        let gentleAttack = 1 / (0.45 * sr)
        let gentleRelease = 1 / (0.38 * sr)
        let breathInc = 1 / (2.45 * sr)
        let alphaHp: Float = 1 - 0.9950
        let alphaLpExhale: Float = 0.030
        let alphaLpInhale: Float = 0.048
        // 32 Hz 1st-order output HPF + soft headroom limiter (matching shared/KeySound.hpp)
        let outHpfR: Float = 1.0 / (1.0 + (twoPi * 32.0) / sr)
        let headroom: Float = 0.72

        var wrote = false
        for i in 0..<frames {
            var desired = target
            let isPreview = previewRemaining > 0
            if isPreview {
                let fade = min(1, Float(previewRemaining) / (0.25 * sr))
                desired = max(desired, 0.92 * fade)
                previewRemaining -= 1
            }
            let attack = isPreview ? previewAttack : gentleAttack
            let release = isPreview ? previewRelease : gentleRelease
            let step = desired * gain
            if step > env { env = min(step, env + attack) }
            else { env = max(step, env - release) }

            if env <= 1e-5 {
                outHpX = 0
                outHpY = 0
                continue
            }

            breathPhase += breathInc
            if breathPhase >= 1 { breathPhase -= 1 }

            var breathEnv: Float = 0.14
            var purrHz: Float = 25.5
            var lpAlpha = alphaLpInhale
            var noiseWeight: Float = 0.72
            if breathPhase < 0.46 {
                let u = breathPhase / 0.46
                let s = sin(pi * u)
                breathEnv = 0.16 + 0.74 * pow(s, 0.85)
                purrHz = 26.2 + 0.8 * sin(twoPi * u)
                lpAlpha = alphaLpInhale
                noiseWeight = 0.76
            } else if breathPhase < 0.52 {
                breathEnv = 0.16
                purrHz = 24.5
            } else if breathPhase < 0.95 {
                let u = (breathPhase - 0.52) / 0.43
                let s = sin(pi * u)
                breathEnv = 0.18 + 0.82 * pow(s, 0.75)
                purrHz = 23.6 - 0.6 * u
                lpAlpha = alphaLpExhale
                noiseWeight = 0.64
            }

            lfoPhase += 0.37 / sr
            if lfoPhase >= 1 { lfoPhase -= 1 }
            purrHz += 0.45 * sin(twoPi * lfoPhase)

            purrPhase += purrHz / sr
            if purrPhase >= 1 { purrPhase -= 1 }

            let th = twoPi * purrPhase
            let harmonic = 0.48 * sin(th) + 0.32 * sin(2 * th + 0.2) + 0.14 * sin(3 * th + 0.4)
            let pulseMod = 0.45 + 0.55 * (0.5 + 0.5 * sin(th))

            let white = rng.bipolar()
            lp1 += lpAlpha * (white - lp1)
            lp2 += lpAlpha * (lp1 - lp2)
            hp += alphaHp * (lp2 - hp)
            let airwayNoise = (lp2 - hp) * 3.8

            let raw = (harmonic * 0.14 + airwayNoise * noiseWeight * pulseMod * 0.18) * breathEnv * env
            let filtered = outHpfR * (outHpY + raw - outHpX)
            outHpX = raw
            outHpY = filtered
            out[i] += headroom * tanh(filtered / headroom)
            wrote = true
        }
        return wrote
    }
}

/// Plays the key sounds and optional cat purr through AVAudioEngine. Call from the main thread;
/// the render block runs on the audio thread and only touches `voices` / `purr` under `lock`.
final class KeySoundEngine {
    static let shared = KeySoundEngine()

    private static let variants = 6
    private static let maxVoices = 24

    private struct Voice {
        let samples: [Float]
        var pos: Int
        let gain: Float
    }

    private var profile: KeySoundProfile = .off
    private var gain: Float = 0
    /// Real recorded 48 kHz mono WAV sample pools for the active mechanical switch profile:
    /// index 0 = down, 1 = up, 2 = wideDown (space/enter/shift...), 3 = wideUp.
    private var keyPools: [[[Float]]] = [[], [], [], []]
    private var profileCache: [KeySoundProfile: [[[Float]]]] = [:]
    private var previewToken: UInt64 = 0
    private var mouseClips: [[Float]] = []
    private var counter: UInt32 = 1

    private var purrMode: PurrMode = .off
    private var purrGain: Float = KeySoundSynth.volumeGain(55)
    private var lastPurrTarget: Float = 0
    private var chimeClip: [Float] = []
    private var swapCueClips: [SkinSwapStyle: [Float]] = [:]

    private let lock: UnsafeMutablePointer<os_unfair_lock> = {
        let p = UnsafeMutablePointer<os_unfair_lock>.allocate(capacity: 1)
        p.initialize(to: os_unfair_lock())
        return p
    }()
    private var voices: [Voice] = []
    private var purr = PurrSynth()

    private var retryAudioAt: TimeInterval = 0
    private var lastVariants = [Int](repeating: -1, count: 4)
    private var lastMouseVariants = [Int](repeating: -1, count: 6)
    private var engine: AVAudioEngine?
    private var stopWork: DispatchWorkItem?

    private init() {}

    /// Switch type (KeySoundProfile raw value) and volume (0...100) from settings.
    func configure(profile rawProfile: Int, volume: Int) {
        let p = KeySoundProfile(rawValue: rawProfile) ?? .off
        gain = KeySoundSynth.volumeGain(volume)
        let hasKeySamples = !keyPools[0].isEmpty
        guard p != profile || (p != .off && (!hasKeySamples || mouseClips.isEmpty)) else { return }
        profile = p
        previewToken &+= 1
        lastVariants = [Int](repeating: -1, count: 4)
        if p == .off {
            keyPools = [[], [], [], []]
            mouseClips = []
            os_unfair_lock_lock(lock)
            voices.removeAll()
            let idle = !purr.isActive
            os_unfair_lock_unlock(lock)
            if idle { scheduleStop() }
            return
        }
        keyPools = loadKeySamplePools(for: p)
        if mouseClips.isEmpty {
            var builtMouse: [[Float]] = []
            for bucket in 0..<3 {
                for down in [true, false] {
                    for v in 0..<Self.variants {
                        builtMouse.append(KeySoundSynth.synthesizeMouseClick(button: bucket, down: down, seed: UInt32(v + 1)))
                    }
                }
            }
            mouseClips = builtMouse
        }
    }

    /// Preload real 48 kHz mono WAV samples from `Resources/Sounds/keys/<profile>/` into memory
    /// so keystrokes trigger with zero audio-thread allocation and zero latency.
    /// Falls back gracefully to synthesized clips if any bundled WAV is unexpectedly missing.
    private func loadKeySamplePools(for profile: KeySoundProfile) -> [[[Float]]] {
        if let cached = profileCache[profile] {
            return cached
        }
        var down: [[Float]] = []
        var up: [[Float]] = []
        var wideDown: [[Float]] = []
        var wideUp: [[Float]] = []

        if let subdir = profile.sampleSubdirectory,
           let urls = Bundle.main.urls(forResourcesWithExtension: "wav", subdirectory: subdir) {
            let targetFormat = AVAudioFormat(standardFormatWithSampleRate: Double(KeySoundSynth.sampleRate), channels: 1)!
            for url in urls.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                let name = url.lastPathComponent
                guard let samples = Self.loadMonoFloatWAV(url: url, targetFormat: targetFormat), !samples.isEmpty else {
                    continue
                }
                if name.hasPrefix("down_") {
                    down.append(samples)
                } else if name.hasPrefix("up_") {
                    up.append(samples)
                } else if name.hasPrefix("wide_up_") {
                    wideUp.append(samples)
                } else if name.hasPrefix("wide_") {
                    wideDown.append(samples)
                }
            }
        }

        // Graceful fallback per bucket if a file is unexpectedly absent.
        if down.isEmpty {
            for v in 0..<Self.variants {
                down.append(KeySoundSynth.synthesize(profile, down: true, wide: false, seed: UInt32(v + 1)))
            }
        }
        if up.isEmpty {
            for v in 0..<Self.variants {
                up.append(KeySoundSynth.synthesize(profile, down: false, wide: false, seed: UInt32(v + 1)))
            }
        }
        if wideDown.isEmpty {
            wideDown = down
        }
        if wideUp.isEmpty {
            wideUp = up
        }

        let pools = [down, up, wideDown, wideUp]
        profileCache[profile] = pools
        return pools
    }

    /// Purring mode (PurrMode raw value) and volume (0...100) from settings.
    func configurePurr(mode rawMode: Int, volume: Int) {
        purrMode = PurrMode(rawValue: rawMode) ?? .off
        purrGain = KeySoundSynth.volumeGain(volume)
        if purrMode == .off { lastPurrTarget = 0 }
        let target = (purrMode == .off) ? Float(0) : lastPurrTarget
        os_unfair_lock_lock(lock)
        purr.setState(targetLevel: target, volumeGain: purrGain)
        let active = purr.isActive || !voices.isEmpty
        os_unfair_lock_unlock(lock)
        if active && target * purrGain > 1e-5 {
            stopWork?.cancel()
            stopWork = nil
            startEngineIfNeeded()
        } else if engine?.isRunning == true && stopWork == nil {
            scheduleStop()
        }
    }

    /// Update continuous purr state from current cat mood values.
    func updatePurrMood(petIntensity: Float, sleepiness: Float, lieIntensity: Float,
                        angerIntensity: Float, dizzyIntensity: Float, scruffDizzyIntensity: Float) {
        let target = KeySoundSynth.purrTargetLevel(
            mode: purrMode, petIntensity: petIntensity, sleepiness: sleepiness,
            lieIntensity: lieIntensity, angerIntensity: angerIntensity,
            dizzyIntensity: dizzyIntensity, scruffDizzyIntensity: scruffDizzyIntensity
        )
        lastPurrTarget = target
        os_unfair_lock_lock(lock)
        purr.setState(targetLevel: target, volumeGain: purrGain)
        os_unfair_lock_unlock(lock)
        let wantPurr = target * purrGain > 1e-5
        if wantPurr {
            stopWork?.cancel()
            stopWork = nil
            startEngineIfNeeded()
        } else if engine?.isRunning == true && stopWork == nil {
            scheduleStop()
        }
    }

    /// Short ~1.8 s warm preview purr used when the user changes purr mode or volume in settings.
    func silencePurr() {
        lastPurrTarget = 0
        os_unfair_lock_lock(lock)
        purr.setState(targetLevel: 0, volumeGain: purrGain)
        os_unfair_lock_unlock(lock)
        if engine?.isRunning == true && stopWork == nil { scheduleStop() }
    }

    func previewPurr() {
        guard purrMode != .off, purrGain > 1e-5 else { return }
        os_unfair_lock_lock(lock)
        purr.triggerPreview(volumeGain: purrGain)
        os_unfair_lock_unlock(lock)
        stopWork?.cancel()
        startEngineIfNeeded()
        scheduleStop()
    }

    func keyDown(wide: Bool) { play(down: true, wide: wide) }
    func keyUp(wide: Bool) { play(down: false, wide: wide) }

    /// Play dedicated mouse microswitch click (follows key sound switch and volume).
    func mouseClick(button: Int, down: Bool) {
        guard profile != .off, !mouseClips.isEmpty, gain > 1e-6 else { return }
        counter = counter &* 1103515245 &+ 12345
        let bucket = (button == 0) ? 0 : (button == 1 ? 1 : 2)
        let kind = bucket * 2 + (down ? 0 : 1)
        var variant = Int((counter >> 16) % UInt32(Self.variants))
        if variant == lastMouseVariants[kind] { variant = (variant + 1) % Self.variants }
        lastMouseVariants[kind] = variant
        let clip = mouseClips[kind * Self.variants + variant]
        os_unfair_lock_lock(lock)
        if voices.count >= Self.maxVoices { voices.removeFirst() }
        voices.append(Voice(samples: clip, pos: 0, gain: gain))
        os_unfair_lock_unlock(lock)
        stopWork?.cancel()
        startEngineIfNeeded()
        scheduleStop()
    }

    /// Play gentle synthesized ~350 ms dual-tone wind-chime once for Pomodoro alerts.
    /// Automatically stops and releases AVAudioEngine once idle.
    func playPomodoroChime() {
        if chimeClip.isEmpty {
            chimeClip = KeySoundSynth.synthesizeChime()
        }
        guard !chimeClip.isEmpty else { return }
        os_unfair_lock_lock(lock)
        if voices.count >= Self.maxVoices { voices.removeFirst() }
        voices.append(Voice(samples: chimeClip, pos: 0, gain: 0.85))
        os_unfair_lock_unlock(lock)
        stopWork?.cancel()
        startEngineIfNeeded()
        scheduleStop()
    }

    /// 播放极轻的换班出招轻音效，完全跟随现有按键音开关与音量。
    func playSwapCue(style: SkinSwapStyle) {
        guard profile != .off, gain > 1e-6 else { return }
        let clip: [Float]
        if let cached = swapCueClips[style] {
            clip = cached
        } else {
            let built = KeySoundSynth.synthesizeSwapCue(style: style)
            swapCueClips[style] = built
            clip = built
        }
        guard !clip.isEmpty else { return }
        let cueGain = min(0.75, gain * 0.88)
        os_unfair_lock_lock(lock)
        if voices.count >= Self.maxVoices { voices.removeFirst() }
        voices.append(Voice(samples: clip, pos: 0, gain: cueGain))
        os_unfair_lock_unlock(lock)
        stopWork?.cancel()
        startEngineIfNeeded()
        scheduleStop()
    }

    private static func loadMonoFloatWAV(url: URL, targetFormat: AVAudioFormat) -> [Float]? {
        guard let file = try? AVAudioFile(forReading: url) else { return nil }
        let frameCount = AVAudioFrameCount(file.length)
        guard frameCount > 0,
              let srcBuffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frameCount) else {
            return nil
        }
        do {
            try file.read(into: srcBuffer)
        } catch {
            return nil
        }
        if file.processingFormat.sampleRate == targetFormat.sampleRate && file.processingFormat.channelCount == 1,
           let ch = srcBuffer.floatChannelData?[0] {
            return Array(UnsafeBufferPointer(start: ch, count: Int(srcBuffer.frameLength)))
        }
        guard let converter = AVAudioConverter(from: file.processingFormat, to: targetFormat) else { return nil }
        let ratio = targetFormat.sampleRate / file.processingFormat.sampleRate
        let outCap = AVAudioFrameCount(ceil(Double(srcBuffer.frameLength) * ratio)) + 64
        guard let dstBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outCap) else { return nil }
        var consumed = false
        var convError: NSError?
        converter.convert(to: dstBuffer, error: &convError) { _, outStatus in
            if consumed {
                outStatus.pointee = .endOfStream
                return nil
            }
            consumed = true
            outStatus.pointee = .haveData
            return srcBuffer
        }
        guard convError == nil, dstBuffer.frameLength > 0, let ch = dstBuffer.floatChannelData?[0] else { return nil }
        return Array(UnsafeBufferPointer(start: ch, count: Int(dstBuffer.frameLength)))
    }

    /// Three-stroke cadence preview ("da - da - spacebar") used when picking a switch type or volume in settings.
    func preview() {
        guard profile != .off, gain > 1e-6 else { return }
        previewToken &+= 1
        let token = previewToken
        let schedule: [(TimeInterval, Bool, Bool)] = [
            (0.000, true,  false),
            (0.062, false, false),
            (0.135, true,  false),
            (0.197, false, false),
            (0.285, true,  true),
            (0.365, false, true),
        ]
        for (delay, down, wide) in schedule {
            if delay == 0 {
                play(down: down, wide: wide)
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self, self.previewToken == token else { return }
                    self.play(down: down, wide: wide)
                }
            }
        }
    }

    static func isWide(_ key: PhysicalKey) -> Bool {
        switch key {
        case .space, .enter, .backspace, .leftShift, .rightShift, .capsLock: return true
        default: return false
        }
    }

    private func play(down: Bool, wide: Bool) {
        let kind = (down ? 0 : 1) + (wide ? 2 : 0)
        guard profile != .off, gain > 0, kind < keyPools.count else { return }
        let pool = keyPools[kind]
        guard !pool.isEmpty else { return }
        counter = counter &* 1103515245 &+ 12345
        var variant = Int((counter >> 16) % UInt32(pool.count))
        if pool.count > 1 && variant == lastVariants[kind] {
            variant = (variant + 1) % pool.count
        }
        lastVariants[kind] = variant
        let clip = pool[variant]
        // Subtle ±1.5% level micro-variation so rapid typing feels organic like a real board.
        let jitterNorm = Float((counter >> 8) & 0xFF) / 127.5 - 1.0
        let playGain = gain * (1.0 + jitterNorm * 0.015)
        os_unfair_lock_lock(lock)
        if voices.count >= Self.maxVoices { voices.removeFirst() }  // drop the oldest
        voices.append(Voice(samples: clip, pos: 0, gain: playGain))
        os_unfair_lock_unlock(lock)
        stopWork?.cancel()
        startEngineIfNeeded()
        scheduleStop()
    }

    private func startEngineIfNeeded() {
        if let running = engine, running.isRunning { return }
        guard ProcessInfo.processInfo.systemUptime >= retryAudioAt else { return }
        let audio = engine ?? makeEngine()
        engine = audio
        do {
            try audio.start()
            retryAudioAt = 0
        } catch {
            // No usable output device right now; try again on the next trigger.
            retryAudioAt = ProcessInfo.processInfo.systemUptime + 1.5
            self.engine = nil
        }
    }

    private func makeEngine() -> AVAudioEngine {
        let engine = AVAudioEngine()
        let format = AVAudioFormat(standardFormatWithSampleRate: Double(KeySoundSynth.sampleRate), channels: 1)!
        let source = AVAudioSourceNode(format: format) { [weak self] isSilence, _, frameCount, bufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
            let frames = Int(frameCount)
            guard let self, let first = buffers.first, let data = first.mData else {
                isSilence.pointee = true
                return noErr
            }
            let out = data.assumingMemoryBound(to: Float.self)
            let sounded = self.render(into: out, frames: frames)
            // Mono format, but copy to any extra buffers the graph hands us.
            for b in buffers.dropFirst() {
                if let d = b.mData { d.copyMemory(from: data, byteCount: frames * MemoryLayout<Float>.size) }
            }
            isSilence.pointee = ObjCBool(!sounded)
            return noErr
        }
        engine.attach(source)
        engine.connect(source, to: engine.mainMixerNode, format: format)
        engine.prepare()
        return engine
    }

    /// Audio thread: mix the active voices + continuous purr into `out` (overwrites). True if anything sounded.
    private func render(into out: UnsafeMutablePointer<Float>, frames: Int) -> Bool {
        out.initialize(repeating: 0, count: frames)
        os_unfair_lock_lock(lock)
        defer { os_unfair_lock_unlock(lock) }
        let hadVoices = !voices.isEmpty
        let hasPurr = purr.isActive
        if !hadVoices && !hasPurr { return false }
        for i in voices.indices {
            let base = voices[i].pos
            let n = max(0, min(frames, voices[i].samples.count - base))
            let g = voices[i].gain
            let samples = voices[i].samples
            samples.withUnsafeBufferPointer { s in
                for j in 0..<n { out[j] += s[base + j] * g }
            }
            voices[i].pos = base + n
        }
        voices.removeAll { $0.pos >= $0.samples.count }
        let purrWrote = hasPurr && purr.renderAdd(into: out, frames: frames)
        if !hadVoices && !purrWrote { return false }
        // Soft limiter: transparent for a single key, never past full scale for a burst.
        for j in 0..<frames { out[j] = tanh(out[j]) }
        return true
    }

    /// Release the audio device ~2 s after the last sound so nothing stays open while idle.
    private func scheduleStop() {
        stopWork?.cancel()
        var work: DispatchWorkItem!
        work = DispatchWorkItem { [weak self] in
            guard let self, self.stopWork === work else { return }
            self.stopWork = nil
            os_unfair_lock_lock(self.lock)
            let busy = !self.voices.isEmpty || self.purr.isActive
            os_unfair_lock_unlock(self.lock)
            if busy {
                self.scheduleStop()
            } else {
                self.stopEngine()
            }
        }
        stopWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: work)
    }

    private func stopEngine() {
        stopWork?.cancel()
        stopWork = nil
        engine?.stop()
        os_unfair_lock_lock(lock)
        voices.removeAll()
        os_unfair_lock_unlock(lock)
    }
}

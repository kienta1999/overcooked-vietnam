#!/usr/bin/env python3
"""Synthesises every sound effect and music track of the game into assets/audio/.

Usage: python3 tools/audio/synth.py   (needs numpy, and ffmpeg for OGG)
Everything is generated from maths with a fixed seed; no samples are used.
Music is rendered into a circular buffer (tails wrap round) so loops are seamless.
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 32000
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "audio")
rng = np.random.default_rng(1975)


def t(sec):
    return np.arange(int(sec * SR)) / SR


def env(sec, attack=0.004, decay=8.0):
    x = t(sec)
    e = np.exp(-x * decay) * np.minimum(1.0, x / max(attack, 1e-4))
    tail = min(len(e), int(0.01 * SR))
    e[-tail:] *= np.linspace(1, 0, tail)
    return e


def sine(freq, sec):
    f = np.broadcast_to(freq, t(sec).shape)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def noise(sec, lo=60.0, hi=12000.0):
    n = len(t(sec))
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    y = np.fft.irfft(spec, n)
    return y / (np.max(np.abs(y)) + 1e-9)


def glide(a, b, sec):
    return a * (b / a) ** (t(sec) / sec)


def mix(*parts):
    """parts: (start_seconds, signal, gain)"""
    n = max(int(s * SR) + len(x) for s, x, _ in parts)
    y = np.zeros(n)
    for s, x, g in parts:
        i = int(s * SR)
        y[i:i + len(x)] += x * g
    return y


def bell(freq, sec=0.6, decay=6.0):
    y = sum(sine(freq * r, sec) * env(sec, 0.002, decay * d) * g
            for r, g, d in ((1, 1, 1), (2.01, .45, 1.6), (3.0, .18, 2.4), (4.2, .08, 3)))
    return y


def wood(freq, sec=0.12):
    return (sine(freq, sec) * env(sec, 0.001, 45) + 0.5 * sine(freq * 2.4, sec) * env(sec, 0.001, 70)
            + 0.3 * noise(sec, 1500, 6000) * env(sec, 0.001, 120))


def bubbles(sec, count, lo=300, hi=900):
    y = np.zeros(int(sec * SR))
    for _ in range(count):
        f = rng.uniform(lo, hi)
        d = rng.uniform(0.03, 0.08)
        b = sine(glide(f, f * 1.7, d), d) * env(d, 0.008, 30)
        i = rng.integers(0, len(y) - len(b))
        y[i:i + len(b)] += b * rng.uniform(0.3, 1.0)
    return y


def water(sec, lo, hi, wobble):
    x = t(sec)
    y = noise(sec, lo, hi) * (0.7 + 0.3 * np.sin(2 * np.pi * wobble * x + rng.uniform(0, 6)))
    return y * np.minimum(1, x / 0.05) * np.minimum(1, (sec - x) / 0.12)


# ---------------------------------------------------------------- effects

def s_chop(v):
    return mix((0, noise(0.09, 900, 5000) * env(0.09, 0.001, 55), .8), (0, wood(190 + 25 * v), .9))


def s_chop_done(v):
    return mix((0, bell(880, .35, 9), .6), (.09, bell(1174.7, .45, 8), .6))


def s_boil(v):
    return mix((0, bubbles(1.0, 26, 220, 700), .7), (0, water(1.0, 200, 1800, 5), .15))


def s_sizzle(v):
    y = noise(1.0, 2500, 7500)
    crack = (rng.random(len(y)) > 0.9975) * rng.uniform(-1, 1, len(y))
    x = t(1.0)
    return (y * 0.35 + np.convolve(crack, env(0.006, 0.0005, 500), "same") * 0.8) * np.minimum(1, x / .06) * np.minimum(1, (1 - x) / .25)


def s_cook_done(v):
    return mix((0, bell(1046.5, .9, 5), .8), (.14, bell(1568, .9, 5), .6))


def s_burn_warning(v):
    beep = (sine(988, .11) + .3 * sine(1976, .11)) * env(.11, .006, 10)
    return mix((0, beep, .8), (.16, beep, .8))


def s_burnt(v):
    return mix((0, noise(.7, 200, 2500) * env(.7, .02, 5), .6), (0, sine(glide(330, 110, .6), .6) * env(.6, .01, 4), .7))


def s_grab(v):
    return mix((0, sine(glide(300 + 40 * v, 620 + 60 * v, .09), .09) * env(.09, .004, 22), .8),
               (0, noise(.04, 1000, 5000) * env(.04, .001, 90), .25))


def s_place(v):
    return mix((0, sine(glide(240 + 30 * v, 110, .11), .11) * env(.11, .002, 30), 1.0), (0, wood(320 + 40 * v), .4))


def s_deny(v):
    a = (sine(233, .11) + .35 * sine(699, .11)) * env(.11, .006, 9)
    b = (sine(185, .16) + .35 * sine(555, .16)) * env(.16, .006, 9)
    return mix((0, a, .8), (.12, b, .8))


def s_trash(v):
    return mix((0, noise(.28, 150, 1500 + 300 * v) * env(.28, .01, 14), .8),
               (.02, sine(glide(180, 70, .25), .25) * env(.25, .003, 14), .9),
               (.06, wood(150 + 20 * v), .5))


def s_pour(v):
    d = 0.6
    return mix((0, water(d, 500, 3500, 11 + v), .35), (0, bubbles(d, 22, 500 + 80 * v, 1400), .5))


def s_wash(v):
    return mix((0, water(.9, 900, 5500, 4), .5), (0, bubbles(.9, 12, 700, 1800), .3))


def s_wash_done(v):
    return mix((0, bell(1318.5, .4, 9), .5), (.08, bell(1760, .4, 9), .45), (.16, bell(2093, .55, 7), .4))


def s_roll_done(v):
    return mix((0, wood(520), .7), (.09, wood(660), .7), (.18, bell(1046.5, .5, 7), .6))


def s_drip_done(v):
    drop = lambda f: sine(glide(f, f * 2.2, .07), .07) * env(.07, .006, 25)
    return mix((0, drop(520), .7), (.13, drop(660), .7), (.28, bell(1396.9, .5, 8), .45))


def s_serve(v):
    base = (659.3, 698.5, 587.3)[v]
    return mix((0, bell(base, .5, 7), .6), (.08, bell(base * 1.26, .5, 7), .6), (.16, bell(base * 1.5, .8, 5), .7),
               (.16, noise(.3, 4000, 9000) * env(.3, .002, 14), .12))


def s_order_new(v):
    return mix((0, bell(1568, .4, 10), .55), (.1, bell(1318.5, .55, 8), .55))


def s_order_expired(v):
    note = lambda f: (sine(f, .24) + .25 * sine(f * 2, .24)) * env(.24, .01, 7)
    return mix((0, note(392), .8), (.2, note(311), .8), (.4, sine(glide(262, 220, .4), .4) * env(.4, .01, 6), .8))


def s_dash(v):
    x = t(.22)
    return noise(.22, 400 + 100 * v, 3500) * np.sin(np.pi * x / .22) ** 2


def s_bump(v):
    return mix((0, sine(glide(170 + 20 * v, 80, .14), .14) * env(.14, .002, 24), 1),
               (0, noise(.05, 300, 2000) * env(.05, .001, 70), .4))


def s_countdown(v):
    return mix((0, wood(660, .2), .9), (0, bell(660, .3, 12), .5))


def s_go(v):
    return mix((0, bell(880, .8, 4), .6), (0, bell(1108.7, .8, 4), .5), (0, bell(1318.5, .9, 4), .5), (0, wood(440, .2), .7))


def s_time_low(v):
    return mix(*[(i * .17, wood(880 if i % 2 == 0 else 700, .14), .9) for i in range(6)])


def s_finish(v):
    notes = (523.3, 587.3, 784, 880, 1046.5)
    parts = [(i * .11, pluck(f, 1.0, .996), .7) for i, f in enumerate(notes)]
    parts += [(.6, bell(f, 1.4, 3), .3) for f in (523.3, 784, 1046.5)]
    return mix(*parts)


def s_star(v):
    return mix((0, bell(1318.5, .7, 5), .6), (.05, bell(1975.5, .7, 6), .45), (0, noise(.35, 5000, 10000) * env(.35, .02, 9), .12))


def s_ui_move(v):
    return wood(700 + 70 * v, .07)


def s_ui_ok(v):
    return mix((0, wood(660), .7), (.05, bell(1320, .25, 14), .4))


def s_ui_back(v):
    return mix((0, wood(560), .7), (.06, wood(400), .7))


def s_thunder(v):
    y = noise(2.4, 30, 260)
    x = t(2.4)
    roll = np.exp(-x * 1.4) * np.minimum(1, x / .08) * (0.65 + 0.35 * np.sin(2 * np.pi * 3.1 * x) * np.sin(2 * np.pi * 1.3 * x + 1))
    return y * roll * np.minimum(1, (2.4 - x) / .3)


def s_whisk(v):
    """Wires ticking round a steel bowl: light bright taps over a soft swirl, no thud (unlike chop)."""
    state = rng.bit_generator.state  # leave every other sound exactly as it was
    d = 0.24
    x = t(d)
    swirl = noise(d, 2200, 6500) * np.sin(np.pi * x / d) * (0.6 + 0.4 * np.sin(2 * np.pi * 13 * x))
    parts = [(0, swirl, .35)]
    for i, f in enumerate((2350, 2900, 2600)):
        tink = (sine(f + 90 * v, .07) + .5 * sine((f + 90 * v) * 1.53, .07)) * env(.07, .001, 60)
        parts.append((.012 + i * .072, tink, .55 - .08 * i))
    out = mix(*parts)
    rng.bit_generator.state = state
    return out


def own_rng(seed):
    """Give a sound its own noise so adding it leaves every other sound and the music unchanged."""
    def wrap(fn):
        def run(v):
            global rng
            shared, rng = rng, np.random.default_rng(seed + v)
            try:
                return fn(v)
            finally:
                rng = shared
        return run
    return wrap


def fade(y, attack, release):
    x = np.arange(len(y)) / SR
    return y * np.minimum(1, x / attack) * np.minimum(1, (len(y) / SR - x) / release)


@own_rng(2101)
def s_train_horn(v):
    """Two long blasts of a diesel air horn: a chord of slightly sour reeds."""
    def blast(sec):
        x = t(sec)
        y = sum(sine(f * (1 + .003 * np.sin(2 * np.pi * 6 * x)), sec) * g
                + sine(f * 2, sec) * g * .45 + sine(f * 3, sec) * g * .25
                for f, g in ((311.1, 1.0), (370.0, .85), (466.2, .6)))
        return fade(np.tanh(y * 1.1) + noise(sec, 600, 3000) * .12, .05, .16)
    return mix((0, blast(.55), .8), (.68, blast(1.15), .9))


@own_rng(2102)
def s_train_pass(v):
    """Rumble swelling and fading, wheels clacking over the rail joints."""
    d = 2.0
    x = t(d)
    swell = np.sin(np.pi * np.clip(x / d, 0, 1)) ** .7
    parts = [(0, (noise(d, 35, 240) * 1.0 + noise(d, 400, 2200) * .22) * swell, .8)]
    for i in range(14):
        at = .1 + i * .13 + (.05 if i % 2 else 0)
        clack = wood(170, .1) + .6 * noise(.1, 800, 3500) * env(.1, .001, 60)
        parts.append((at, clack, .55 * np.sin(np.pi * at / d)))
    return mix(*parts)


@own_rng(2103)
def s_scooter_horn(v):
    """The little "bim bim" of a city scooter."""
    def bim(sec):
        y = sine(523.3, sec) + .8 * sine(659.3, sec) + .4 * sine(1046.5, sec) + .25 * sine(1570, sec)
        return fade(np.tanh(y * 1.4), .006, .025)
    return mix((0, bim(.12), .8), (.18, bim(.2), .85))


@own_rng(2104)
def s_scooter_pass(v):
    """A small engine going by, the pitch dropping as it passes."""
    d = 1.1
    x = t(d)
    f = (118 + 9 * v) * (1.18 - .36 / (1 + np.exp(-(x - .55) * 11)))
    engine = sum(sine(f * k, d) / k for k in range(1, 9))
    putter = .7 + .3 * np.sign(sine(f / 2, d))
    y = engine * putter + noise(d, 500, 3000) * .35
    return fade(y * np.exp(-((x - .55) / .36) ** 2), .03, .12)


@own_rng(2105)
def s_hit(v):
    """A fat bonk, something clattering, then dizzy chimes."""
    parts = [(0, sine(glide(210, 55, .22), .22) * env(.22, .002, 13), 1.0),
             (0, noise(.14, 200, 2500) * env(.14, .001, 35), .7),
             (.02, wood(240, .15), .6)]
    for i in range(3):
        parts.append((.09 + i * .06, wood(rng.uniform(500, 900), .09), .3))
    for i, f in enumerate((1568, 1318.5, 1760, 1396.9)):
        parts.append((.24 + i * .1, bell(f * (1 + .02 * v), .3, 12), .28 - .04 * i))
    return mix(*parts)


@own_rng(2106)
def s_boat_dock(v):
    """Wood nudging the post, a creak and a slosh."""
    creak = sine(glide(140, 190, .22), .22) * (1 + .8 * np.sign(sine(34, .22))) * env(.22, .03, 9)
    return mix((0, wood(150, .18), 1.0), (.005, noise(.06, 150, 900) * env(.06, .001, 60), .5),
               (.1, creak, .18), (.06, fade(water(.5, 250, 1800, 3), .04, .3), .22), (.16, wood(125, .14), .45))


@own_rng(2107)
def s_throw(v):
    """A short airy whoosh rising as the arm comes through, with a tiny pop at the release."""
    d = 0.24
    x = t(d)
    low = noise(d, 300 + 60 * v, 1600)
    high = noise(d, 1400, 4500 + 500 * v)
    turn = x / d
    air = (low * (1 - turn) + high * turn) * np.sin(np.pi * turn ** .7) ** 2
    pop = sine(glide(430 + 50 * v, 820 + 70 * v, .035), .035) * env(.035, .003, 70)
    return mix((0, air, .9), (.02, pop, .35))


@own_rng(2108)
def s_catch(v):
    """Something soft slapping into two palms."""
    return mix((0, noise(.07, 500, 2800 + 500 * v) * env(.07, .001, 65), .9),
               (0, sine(glide(280 + 30 * v, 150, .09), .09) * env(.09, .002, 36), .8),
               (.014, noise(.04, 900, 3500) * env(.04, .001, 90), .45))


@own_rng(2109)
def s_land(v):
    """A small dull thud on the floor, with a little grit."""
    return mix((0, sine(glide(150 + 18 * v, 62, .14), .14) * env(.14, .002, 27), 1.0),
               (0, noise(.09, 120, 900) * env(.09, .001, 45), .55),
               (.02, noise(.08, 1800, 4500) * env(.08, .004, 50), .1))


@own_rng(2110)
def s_splash_in(v):
    """Plop: the note of a drop going under, then a few bubbles and spray."""
    plop = sine(glide(210 + 30 * v, 620 + 60 * v, .11), .11) * env(.11, .008, 20)
    spray = noise(.22, 1200, 5000) * env(.22, .012, 17)
    return mix((0, spray, .3), (.015, plop, 1.0), (.1, fade(bubbles(.24, 6, 320, 800), .01, .06), .35))


@own_rng(2301)
def s_combo_up(v):
    """Three quick bells climbing, a little after the serving chime so both are heard."""
    notes = (784.0, 987.8, 1318.5)
    parts = [(.2 + i * .075, bell(f, .28 + .14 * i, 9 - i * 2), .5 + .12 * i) for i, f in enumerate(notes)]
    parts.append((.35, noise(.3, 5000, 10000) * env(.3, .01, 12), .12))
    return mix(*parts)


@own_rng(2302)
def s_combo_lost(v):
    """Something cracking, then two notes sagging."""
    crack = noise(.09, 700, 5000) * env(.09, .001, 55)
    def sag(f, sec):
        y = sine(glide(f, f * .84, sec), sec) + .3 * sine(glide(f * 2, f * 1.68, sec), sec)
        return y * env(sec, .008, 8)
    return mix((0, crack, .55), (0, wood(210, .1), .6), (.07, sag(440, .2), .75), (.23, sag(311, .42), .75))


@own_rng(2303)
def s_switch(v):
    """A quick hop from one cook to the other: a swish and two rising blips."""
    d = .2
    x = t(d)
    swish = noise(d, 900, 4500) * np.sin(np.pi * x / d) ** 3
    blip = lambda f: sine(glide(f, f * 1.35, .07), .07) * env(.07, .004, 30)
    return mix((0, swish, .3), (0, blip(520 + 40 * v), .8), (.075, blip(780 + 60 * v), .9))


def edges(y, sec):
    """Equal power fade in and out, so that pieces played one over the other's tail join up."""
    n = int(sec * SR)
    ramp = np.sin(np.linspace(0, np.pi / 2, n))
    y[:n] *= ramp
    y[-n:] *= ramp[::-1]
    return y


def crackles(sec, count, lo, hi):
    """Small dry snaps scattered over `sec` seconds, most of them quiet."""
    y = np.zeros(int(sec * SR))
    for _ in range(count):
        d = rng.uniform(0.004, 0.016)
        snap = noise(d, lo, hi * rng.uniform(0.6, 1.0)) * env(d, 0.0004, 380)
        i = rng.integers(0, len(y) - len(snap))
        y[i:i + len(snap)] += snap * rng.uniform(0.15, 1.0) ** 2
    return y


@own_rng(2201)
def s_fire_start(v):
    """Whoomp: the air catching, a soft thump under it, then the first crackles."""
    d = 0.8
    x = t(d)
    body = noise(d, 60, 420 + 90 * v) * np.minimum(1, x / .11) ** 2 * np.exp(-np.maximum(x - .11, 0) * 6.5)
    air = noise(d, 500, 2600) * np.exp(-((x - .12) / .09) ** 2)
    thump = sine(glide(120 + 14 * v, 48, .3), .3) * env(.3, .02, 10)
    return mix((0, fade(body, .005, .08), .9), (0, fade(air, .005, .05), .28), (.04, thump, .7),
               (.16, crackles(.6, 16, 900, 6000), .45))


@own_rng(2210)
def s_fire_loop(v):
    """About a second of a small fire: a low breathing roar and crackles. Repeated while it burns."""
    d = 1.12
    x = t(d)
    roar = noise(d, 90, 700) * (0.8 + 0.2 * np.sin(2 * np.pi * (2.6 + 0.4 * v) * x + v))
    hiss = noise(d, 2000, 6000)
    return edges(mix((0, roar, .34), (0, hiss, .035), (0, crackles(d, 34, 900, 7000), .95)), .12)


@own_rng(2220)
def s_spray(v):
    """The hiss of the extinguisher, a little over a quarter of a second."""
    d = 0.32
    x = t(d)
    y = noise(d, 1800 + 200 * v, 8500) * (0.9 + 0.1 * np.sin(2 * np.pi * 31 * x))
    return edges(y + noise(d, 350, 1500) * .35, .065)


@own_rng(2230)
def s_fire_out(v):
    """Water on a hot pan: a sizzle that dies away with a few last spits."""
    d = 0.95
    x = t(d)
    y = noise(d, 2200 - 300 * v, 7800) * np.exp(-x * 4.2) * np.minimum(1, x / .015)
    low = noise(d, 300, 1400) * np.exp(-x * 7) * np.minimum(1, x / .015)
    return fade(mix((0, y, .8), (0, low, .35), (0, crackles(d, 14, 2000, 8000) * np.exp(-x * 2.5), .5)), .004, .2)


# ---------------------------------------------------------------- Chằn Tinh

def growl(f0, f1, sec, rough=31.0, seed_shift=0.0):
    """A big throat: stacked saw-like harmonics that rattle, with breath over them."""
    x = t(sec)
    f = glide(f0, f1, sec) * (1 + .025 * np.sin(2 * np.pi * 7.3 * x + seed_shift))
    voice = sum(sine(f * k, sec) * g for k, g in ((1, .7), (2, 1.0), (3, .75), (4, .55), (5, .4), (6, .28), (8, .16)))
    rattle = .62 + .38 * np.sin(2 * np.pi * rough * x + 2.0 * np.sin(2 * np.pi * 3.7 * x))
    return np.tanh(voice * .8 * rattle) + noise(sec, 180, 1400) * .28 * rattle


@own_rng(2401)
def s_ogre_roar(v):
    """A long roar that swells, shakes and falls away."""
    d = 1.6
    return mix((0, fade(growl(92, 68, d, 27), .14, .5), 1.0),
               (.05, fade(growl(139, 99, d - .2, 33, 1.0), .2, .4), .45),
               (0, fade(noise(d, 250, 2200), .25, .7), .25),
               (.02, sine(glide(62, 44, 1.2), 1.2) * env(1.2, .15, 2.4), .5))


@own_rng(2402)
def s_ogre_growl(v):
    """"Hừmmm": a short rumble that rises at the end, the warning of each attack."""
    d = .72
    x = t(d)
    f0 = 84 + 9 * v
    bend = f0 * (1 + .45 * np.clip((x - .4) / .3, 0, 1) ** 2)
    voice = sum(sine(bend * k, d) / k ** .7 for k in range(1, 8))
    rattle = .6 + .4 * np.sin(2 * np.pi * (24 + 4 * v) * x)
    return fade(np.tanh(voice * rattle * .7) + noise(d, 150, 900) * .2, .07, .16)


@own_rng(2403)
def s_ogre_eat(v):
    """A gulp and two wet chomps, then a pleased little "mm"."""
    chomp = lambda f: mix((0, sine(glide(f, f * .45, .1), .1) * env(.1, .003, 30), 1.0),
                          (0, noise(.08, 400, 2600) * env(.08, .002, 45), .6),
                          (.012, wood(f * 1.5, .08), .35))
    x = t(.3)
    mm = sum(sine((150 + 12 * v) * (1 + .12 * x / .3) * k, .3) / k ** 1.3 for k in (1, 2, 3, 4))
    gulp = sine(glide(150, 340 + 30 * v, .12), .12) * env(.12, .02, 16)
    return mix((0, chomp(230 + 25 * v), .9), (.14, chomp(205 + 25 * v), .8), (.28, gulp, .8),
               (.38, fade(mm, .05, .12), .28))


@own_rng(2404)
def s_ogre_angry(v):
    """Two barks of temper and a fist on the wall."""
    bark = lambda f, sec: fade(growl(f, f * .8, sec, 38), .02, .12)
    thud = mix((0, sine(glide(120, 50, .2), .2) * env(.2, .002, 16), 1.0), (0, noise(.1, 150, 1500) * env(.1, .001, 40), .5))
    return mix((0, bark(130, .3), .85), (.34, bark(112, .55), 1.0), (.12, thud, .7), (.55, thud, .8))


@own_rng(2405)
def s_slam(v):
    """The fist lands: a deep boom, a crack of tiles and grit raining back down."""
    boom = sine(glide(96, 34, .5), .5) * env(.5, .002, 8)
    body = noise(.45, 40, 420) * env(.45, .002, 10)
    crack = noise(.09, 900, 5000) * env(.09, .001, 50)
    grit = crackles(.6, 26, 1200, 6000) * np.exp(-t(.6) * 4.0)
    return mix((0, boom, 1.0), (0, body, .8), (0, crack, .45), (.004, wood(130, .16), .5), (.08, grit, .4))


@own_rng(2406)
def s_ogre_breath(v):
    """A great indrawn breath, then the blast of fire."""
    suck_time, blow_time = .7, .9
    x = t(suck_time)
    turn = x / suck_time
    suck = (noise(suck_time, 250, 1100) * (1 - turn) + noise(suck_time, 800, 3200) * turn) * turn ** 1.6
    y = t(blow_time)
    blast = noise(blow_time, 90, 900) * np.minimum(1, y / .05) * np.exp(-np.maximum(y - .3, 0) * 5)
    air = noise(blow_time, 900, 4500) * np.minimum(1, y / .05) * np.exp(-y * 4)
    return mix((0, fade(suck, .05, .02), .55), (suck_time, fade(blast, .01, .1), 1.0),
               (suck_time, fade(air, .01, .1), .35),
               (suck_time + .1, crackles(.7, 22, 900, 6000) * np.exp(-t(.7) * 2.5), .5),
               (suck_time, sine(glide(110, 55, .5), .5) * env(.5, .02, 6), .5))


@own_rng(2407)
def s_ogre_full(v):
    """A round, happy burp, a tune of bells going up and a yawn sinking into a snore."""
    d = .45
    x = t(d)
    f = glide(120, 82, d) * (1 + .05 * np.sin(2 * np.pi * 17 * x))
    burp = np.tanh(sum(sine(f * k, d) / k for k in range(1, 10)) * 1.2) * (.7 + .3 * np.sin(2 * np.pi * 22 * x))
    snore = noise(.8, 90, 500) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 26 * t(.8)))) * np.sin(np.pi * t(.8) / .8) ** 2
    parts = [(0, fade(burp, .02, .1), .7)]
    parts += [(.45 + i * .12, bell(f0, .7, 5), .35) for i, f0 in enumerate((523.3, 659.3, 784, 1046.5))]
    parts += [(1.35, snore, .5)]
    return mix(*parts)


@own_rng(2408)
def s_ogre_sad(v):
    """A grumbling wail that sags, and an empty stomach."""
    def sag(f, sec):
        y = sum(sine(glide(f, f * .62, sec) * k, sec) / k for k in range(1, 8))
        return fade(np.tanh(y * .9) * (.75 + .25 * np.sin(2 * np.pi * 6 * t(sec))), .06, .2)
    tummy = fade(growl(70, 118, .5, 13), .1, .2)
    return mix((0, sag(196, .55), .8), (.5, sag(165, .9), .9), (1.25, tummy, .45))


SFX = {  # name: (function, variants, peak)
    "chop": (s_chop, 3, .7), "chop_done": (s_chop_done, 1, .6), "boil": (s_boil, 1, .45),
    "sizzle": (s_sizzle, 1, .4), "cook_done": (s_cook_done, 1, .65), "burn_warning": (s_burn_warning, 1, .55),
    "burnt": (s_burnt, 1, .65), "grab": (s_grab, 3, .55), "place": (s_place, 3, .65), "deny": (s_deny, 1, .55),
    "trash": (s_trash, 3, .65), "pour": (s_pour, 3, .55), "wash": (s_wash, 3, .4), "wash_done": (s_wash_done, 1, .55),
    "roll_done": (s_roll_done, 1, .6), "drip_done": (s_drip_done, 1, .55), "serve": (s_serve, 3, .7),
    "order_new": (s_order_new, 1, .45), "order_expired": (s_order_expired, 1, .6), "dash": (s_dash, 3, .35),
    "bump": (s_bump, 3, .6), "countdown": (s_countdown, 1, .65), "go": (s_go, 1, .7), "time_low": (s_time_low, 1, .55),
    "finish": (s_finish, 1, .75), "star": (s_star, 1, .65), "ui_move": (s_ui_move, 3, .3), "ui_ok": (s_ui_ok, 1, .5),
    "ui_back": (s_ui_back, 1, .45), "thunder": (s_thunder, 1, .75),
    "whisk": (s_whisk, 3, .45),
    "train_horn": (s_train_horn, 1, .72), "train_pass": (s_train_pass, 1, .72),
    "scooter_horn": (s_scooter_horn, 1, .55), "scooter_pass": (s_scooter_pass, 2, .5),
    "hit": (s_hit, 3, .72), "boat_dock": (s_boat_dock, 2, .5),
    "throw": (s_throw, 3, .5), "catch": (s_catch, 2, .55), "land": (s_land, 3, .55), "splash_in": (s_splash_in, 2, .55),
    "fire_start": (s_fire_start, 2, .6), "fire_loop": (s_fire_loop, 3, .34), "spray": (s_spray, 3, .28),
    "fire_out": (s_fire_out, 2, .45),
    "combo_up": (s_combo_up, 1, .65), "combo_lost": (s_combo_lost, 1, .6), "switch": (s_switch, 3, .5),
    "ogre_roar": (s_ogre_roar, 1, .8), "ogre_growl": (s_ogre_growl, 2, .65), "ogre_eat": (s_ogre_eat, 3, .6),
    "ogre_angry": (s_ogre_angry, 1, .75), "slam": (s_slam, 2, .85), "ogre_breath": (s_ogre_breath, 1, .7),
    "ogre_full": (s_ogre_full, 1, .7), "ogre_sad": (s_ogre_sad, 1, .7),
}


# ---------------------------------------------------------------- instruments

def pluck(freq, sec, damp=0.995, bright=0.55):
    """Karplus-Strong string, processed one period at a time."""
    period = SR / freq
    n = int(period)
    frac = period - n
    burst = rng.uniform(-1, 1, n)
    burst = bright * burst + (1 - bright) * np.roll(burst, 1)
    burst -= burst.mean()
    total = int(sec * SR)
    # fractional delay by resampling a slightly detuned integer-period render
    stretch = period / n
    need = int(total / stretch) + n + 2
    y = np.zeros(need)
    y[:n] = burst
    prev = burst
    for i in range(n, need, n):
        nxt = damp * 0.5 * (prev + np.concatenate(([prev[-1]], prev[:-1])))
        y[i:i + n] = nxt[:len(y[i:i + n])]
        prev = nxt
    out = np.interp(np.arange(total) / stretch, np.arange(need), y)
    fade = int(0.08 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)
    return out * np.minimum(1, t(sec)[:total] / 0.002)


def flute(freq, sec):
    x = t(sec)
    vib = 1 + 0.008 * np.sin(2 * np.pi * 5.2 * x) * np.minimum(1, x / 0.35)
    scoop = 1 - 0.03 * np.exp(-x * 28)
    f = freq * vib * scoop
    y = sine(f, sec) + 0.22 * sine(f * 2, sec) + 0.07 * sine(f * 3, sec)
    y += noise(sec, freq * 1.5, freq * 4) * 0.07
    a = np.minimum(1, x / 0.07) * np.minimum(1, (sec - x) / 0.12)
    return y * a * (0.9 + 0.1 * np.sin(2 * np.pi * 5.2 * x))


def bass(freq, sec):
    return (sine(freq, sec) + 0.25 * sine(freq * 2, sec)) * env(sec, 0.01, 3.2)


def drum():
    return mix((0, sine(glide(130, 62, .25), .25) * env(.25, .003, 16), 1), (0, noise(.04, 200, 1500) * env(.04, .001, 90), .2))


def shaker():
    return noise(.07, 5000, 10000) * env(.07, .012, 60)


def big_drum():
    return mix((0, sine(glide(92, 47, .4), .4) * env(.4, .004, 9), 1), (0, noise(.07, 80, 700) * env(.07, .001, 45), .35))


# Pentatonic scale C D F G A; degree 0 = C4, 5 = C5 ...
SCALE = (0, 2, 5, 7, 9)


def hz(degree, base=261.63):
    octave, step = divmod(degree, 5)
    return base * 2 ** ((12 * octave + SCALE[step]) / 12)


class Loop:
    def __init__(self, bpm, bars):
        self.beat = 60.0 / bpm
        self.n = int(round(bars * 4 * self.beat * SR))
        self.buf = np.zeros((self.n, 2))

    def add(self, beat, sig, gain, pan=0.0, jitter=0.004):
        i = int((beat * self.beat + rng.uniform(0, jitter)) * SR) % self.n
        lr = np.array([np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)])
        idx = (i + np.arange(len(sig))) % self.n
        np.add.at(self.buf, idx, np.outer(sig, lr) * gain)

    def render(self, wet=0.18):
        ir_t = t(1.1)
        out = np.zeros_like(self.buf)
        for c in range(2):
            ir = noise(1.1, 250, 3500) * np.exp(-ir_t * 5.0)
            ir[:int(.012 * SR)] = 0
            ir /= np.sqrt(np.sum(ir ** 2))
            full = np.zeros(self.n)
            full[:len(ir)] = ir
            conv = np.fft.irfft(np.fft.rfft(self.buf[:, c]) * np.fft.rfft(full), self.n)
            out[:, c] = self.buf[:, c] + wet * conv
        # gentle roll-off so nothing is harsh (circular, keeps the loop seamless)
        f = np.fft.rfftfreq(self.n, 1 / SR)
        h = 1 / np.sqrt(1 + (f / 7000.0) ** 4) / np.sqrt(1 + (45.0 / np.maximum(f, 1)) ** 4)
        for c in range(2):
            out[:, c] = np.fft.irfft(np.fft.rfft(out[:, c]) * h, self.n)
        out = np.tanh(out / np.max(np.abs(out)) * 1.3)
        return out / np.max(np.abs(out)) * 0.8


# Each phrase is two bars: (beat, degree, length in beats)
def song(bpm, bars, roots, phrases, lead_order, pluck_pattern, drums, flute_from=8, seed_gain=1.0):
    lp = Loop(bpm, bars)
    for bar in range(bars):
        root = roots[bar % len(roots)]
        b0 = bar * 4
        # bass on 1 and 3
        lp.add(b0, bass(hz(root, 65.41), 1.1), 0.34)
        lp.add(b0 + 2, bass(hz(root + 3, 65.41), 0.9), 0.24)
        # zither accompaniment
        for beat, step in pluck_pattern:
            lp.add(b0 + beat, pluck(hz(root + step, 130.81), 1.3, 0.994, 0.4), 0.2, -0.45)
        for beat, kind, g in drums:
            if kind == "d":
                lp.add(b0 + beat, drum(), g)
            elif kind == "s":
                lp.add(b0 + beat, shaker(), g, 0.5)
            elif kind == "t":  # the big festival drum
                lp.add(b0 + beat, big_drum(), g, -0.15)
            else:
                lp.add(b0 + beat, wood(820 if kind == "w" else 610, .12), g, 0.3)
    for i in range(bars // 2):
        phrase = phrases[lead_order[i % len(lead_order)]]
        start = i * 8
        use_flute = (i * 2) % (flute_from * 2) >= flute_from
        for beat, deg, length in phrase:
            dur = length * lp.beat
            if use_flute:
                lp.add(start + beat, flute(hz(deg + 5), max(0.2, dur * 0.95)), 0.2 * seed_gain, 0.15)
            else:
                lp.add(start + beat, pluck(hz(deg + 5), dur + 0.9, 0.997, 0.6), 0.42 * seed_gain, 0.2)
                if length >= 2:  # tremolo on long notes, a zither habit
                    for k in range(1, int(length * 2)):
                        lp.add(start + beat + k * 0.5, pluck(hz(deg + 5), 0.5, 0.993), 0.11, 0.2)
        if use_flute:  # soft echo of the tune on strings
            for beat, deg, length in phrase[::2]:
                lp.add(start + beat + 0.5, pluck(hz(deg), 1.0, 0.995), 0.13, 0.55)
    return lp.render()


def music():
    menu_phr = {
        "a": [(0, 3, 1.5), (1.5, 4, .5), (2, 5, 2), (4, 4, 1), (5, 3, 1), (6, 2, 2)],
        "b": [(0, 2, 1), (1, 3, 1), (2, 4, 1.5), (3.5, 3, .5), (4, 1, 1), (5, 2, 1), (6, 0, 2)],
        "c": [(0, 5, 1.5), (1.5, 6, .5), (2, 7, 2), (4, 6, 1), (5, 5, 1), (6, 3, 2)],
    }
    day_phr = {
        "a": [(0, 5, .5), (.5, 4, .5), (1, 5, 1), (2, 3, 1), (3, 4, 1), (4, 5, .5), (4.5, 6, .5), (5, 7, 1), (6, 5, 1.5)],
        "b": [(0, 7, 1), (1, 6, .5), (1.5, 5, .5), (2, 4, 1), (3, 3, 1), (4, 2, .5), (4.5, 3, .5), (5, 4, 1), (6, 3, 2)],
        "c": [(0, 8, 1), (1.5, 7, .5), (2, 8, .5), (2.5, 7, .5), (3, 5, 1), (4, 6, 1), (5, 4, .5), (5.5, 3, .5), (6, 5, 2)],
    }
    night_phr = {
        "a": [(0, 2, 1), (1, 4, 1), (2, 5, 1.5), (3.5, 4, .5), (4, 3, 2), (6.5, 2, .5), (7, 1, 1)],
        "b": [(0, 4, 1.5), (1.5, 3, .5), (2, 2, 1), (3, 0, 1), (4, 1, 1), (5, 2, 1), (6, 2, 2)],
        "c": [(0, 7, 2), (2, 5, 1), (3, 6, 1), (4, 5, .5), (4.5, 4, .5), (5, 3, 1), (6, 4, 2)],
    }
    return {
        "menu": song(80, 16, [0, 0, 2, 3, 0, 4, 3, 0], menu_phr, "abacabcb",
                     [(0, 0), (1, 3), (1.5, 5), (2.5, 7), (3, 5)],
                     [(0, "d", .18), (2, "w", .1), (3.5, "s", .06)], flute_from=8),
        "day": song(108, 24, [0, 0, 3, 3, 2, 4, 3, 0], day_phr, "ababcbabacab",
                    [(.5, 3), (1.5, 5), (2.5, 3), (3.5, 7)],
                    [(0, "d", .3), (2, "d", .2), (1, "w", .15), (3, "w", .15), (3.5, "k", .1),
                     (.5, "s", .09), (1.5, "s", .09), (2.5, "s", .09), (3.5, "s", .09)], flute_from=8),
        "night": song(92, 20, [0, 0, 4, 4, 2, 2, 3, 0], night_phr, "ababcabcab",
                      [(0, 0), (.75, 3), (1.5, 5), (2.5, 6), (3.25, 3)],
                      [(0, "d", .26), (2.5, "d", .16), (2, "k", .13), (1, "s", .08), (3, "s", .08), (3.5, "w", .08)],
                      flute_from=6),
    }


def boss_music():
    """Trống hội and a hurried đàn: the last feast. It draws on its own noise, so the other tracks
    stay as they were."""
    global rng
    phrases = {
        "a": [(0, 2, .5), (.5, 2, .5), (1, 4, .5), (1.5, 5, .5), (2, 4, 1), (3, 2, 1), (4, 5, .5), (4.5, 5, .5),
              (5, 6, .5), (5.5, 5, .5), (6, 4, 2)],
        "b": [(0, 7, 1), (1, 6, .5), (1.5, 5, .5), (2, 7, .5), (2.5, 8, .5), (3, 7, 1), (4, 5, .5), (4.5, 4, .5),
              (5, 5, .5), (5.5, 6, .5), (6, 7, 2)],
        "c": [(0, 9, 1.5), (1.5, 8, .5), (2, 7, 1), (3, 5, 1), (4, 6, .5), (4.5, 5, .5), (5, 4, .5), (5.5, 2, .5),
              (6, 2, 2)],
    }
    shared, rng = rng, np.random.default_rng(2500)
    try:
        return song(132, 24, [2, 2, 3, 0, 2, 2, 4, 1], phrases, "aabaccbaabcb",
                    [(0, 0), (.5, 0), (1, 3), (1.5, 0), (2, 5), (2.5, 0), (3, 3), (3.5, 5)],
                    [(0, "t", .42), (.75, "d", .16), (1.5, "t", .26), (2, "d", .3), (2.75, "d", .14),
                     (3, "t", .3), (3.5, "d", .2), (3.75, "d", .2), (1, "k", .15), (3, "w", .13),
                     (.5, "s", .09), (1.5, "s", .09), (2.5, "s", .09), (3.5, "s", .09)], flute_from=8)
    finally:
        rng = shared


def write_wav(path, y, channels=1):
    data = (np.clip(y, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def main():
    os.makedirs(os.path.join(OUT, "sfx"), exist_ok=True)
    os.makedirs(os.path.join(OUT, "music"), exist_ok=True)
    for name, (fn, variants, peak) in SFX.items():
        for v in range(variants):
            y = fn(v)
            y = y / (np.max(np.abs(y)) + 1e-9) * peak
            write_wav(os.path.join(OUT, "sfx", "%s_%d.wav" % (name, v)), y)
    for name, y in dict(music(), boss=boss_music()).items():
        with tempfile.TemporaryDirectory() as tmp:
            src = os.path.join(tmp, name + ".wav")
            write_wav(src, y, 2)
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-c:a", "libvorbis", "-q:a", "3",
                            "-map_metadata", "-1", "-fflags", "+bitexact",
                            os.path.join(OUT, "music", name + ".ogg")], check=True)
        print(name, "%.1f s" % (len(y) / SR))


if __name__ == "__main__":
    main()

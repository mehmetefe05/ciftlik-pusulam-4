"""Gerçek araçlardan esinlenen modeller (oyundaki adlar değiştirilmiş; logo, amblem ve marka adı yok).

Ölçüler metre. Profil noktaları (arkadan uzaklık d, yükseklik z) olarak yazılır, u = d / L'ye çevrilir.
Çalıştırma: python3 modeller.py [ad ...]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import araba as B  # noqa: E402


def _u(L, pts, olcek=1.0):
    return [(min(1.0, max(0.0, d / L)), z * olcek) for d, z in pts]


def model(L, W, H, R, on_ask, arka_ask, ust, alt, kemer, gen, tavan, **kw):
    """d-tabanlı profilleri u'ya çevirir; gen ve tavan yarım genişliğe oran olarak verilir."""
    w = W / 2
    s = dict(
        L=L, W=W, R=R, teker_gen=0.2, on_aks=on_ask, arka_aks=arka_ask,
        ust=_u(L, ust), alt=_u(L, alt), kemer=_u(L, kemer),
        gen=[(d / L, k * w) for d, k in gen], tavan=[(d / L, k * w) for d, k in tavan],
        omuz_r=0.05, tavan_r=0.12, sis=0.012, egim=0.05, alt_r=0.08,
        yan_cam=(0.25, 0.75), b_direk=[0.5], on_cam=(0.6, 0.75), arka_cam=(0.2, 0.32),
        kapi_cizgi=[0.3, 0.5, 0.74], kemer_y=0.95, kol_u=[0.4, 0.62], ayna_u=0.74,
        kaput=(0.77, 0.98), bagaj=None, egzoz=[1], jant="bes", jant_oran=0.66,
        on_yuz=[], arka_yuz=[],
        # eski yüz parametreleri (yuz_kur kullanıldığında yalnız iç mekân/anten için)
        far_ebat=(0.4, 0.14), stop_ebat=(0.3, 0.12), izgara=dict(z=0.7, en=0.5, boy=0.1),
    )
    s.update(kw)
    # d cinsinden verilmiş aralıkları u'ya çevir
    # tarifte bütün aralıklar arkadan uzaklık (metre) olarak verilir: u'ya çevir
    for k in ("yan_cam", "on_cam", "arka_cam", "kaput", "bagaj"):
        if s.get(k) and k in kw:
            s[k] = (s[k][0] / L, min(0.995, s[k][1] / L))
    for k in ("b_direk", "kapi_cizgi", "kol_u"):
        if s.get(k) and k in kw:
            s[k] = [x / L for x in s[k]]
    if "ayna_u" in kw:
        s["ayna_u"] /= L
    return s


def plaka(z, kal=0.008):
    return [dict(x=0.0, z=z, e=(0.52, 0.11), m="plaka", k="siyah", bicim=10.0, nu=4, nv=2, cift=False, kal=kal),
            dict(x=-0.215, z=z, e=(0.045, 0.1), m="plaka_mavi", bicim=10.0, nu=2, nv=2, cift=False, kal=kal + 0.0015, lod0=True)]


def plaka_arka(z, kal=0.008):
    return [dict(x=0.0, z=z, e=(0.52, 0.11), m="plaka", k="siyah", bicim=10.0, nu=4, nv=2, cift=False, kal=kal),
            dict(x=0.215, z=z, e=(0.045, 0.1), m="plaka_mavi", bicim=10.0, nu=2, nv=2, cift=False, kal=kal + 0.0015, lod0=True)]


# ------------------------------------------------------------------ Şahan (Doğan/Şahin esinli, 1990'lar)
def sahan():
    L, W = 4.23, 1.65
    return model(
        L, W, 1.39, 0.29, 0.82, 0.92,
        ust=[(0, 0.93), (0.015, 0.975), (0.05, 0.99), (0.95, 1.0), (1.02, 1.04), (1.4, 1.36), (1.55, 1.39), (2.55, 1.39),
             (2.68, 1.36), (3.2, 1.0), (3.3, 0.99), (4.1, 0.955), (4.2, 0.93), (4.23, 0.88)],
        alt=[(0, 0.36), (0.02, 0.28), (0.1, 0.24), (4.1, 0.24), (4.21, 0.28), (4.23, 0.36)],
        kemer=[(0, 0.95), (4.23, 0.94)],
        gen=[(0, 0.95), (0.02, 0.99), (0.08, 1.0), (4.15, 1.0), (4.21, 0.99), (4.23, 0.96)],
        tavan=[(0, 0.95), (0.95, 0.94), (1.4, 0.84), (2.6, 0.84), (3.2, 0.93), (4.23, 0.95)],
        teker_gen=0.18, omuz_r=0.015, tavan_r=0.04, sis=0.0, egim=0.01, alt_r=0.04,
        yan_cam=(1.06, 3.17), b_direk=[2.1], on_cam=(2.68, 3.2), arka_cam=(1.0, 1.4),
        kapi_cizgi=[1.18, 2.1, 3.15], kol_u=[1.65, 2.7], ayna_u=3.12, kemer_y=0.94,
        kaput=(3.28, 4.15), bagaj=(0.12, 0.95), jant="celik", jant_oran=0.6, egzoz=[1], mars_malz="siyah",
        on_yuz=[
            dict(x=0.565, z=0.74, e=(0.38, 0.19), m="krom", bicim=12.0, kal=0.006, nu=6, nv=4),
            dict(x=0.565, z=0.74, e=(0.34, 0.15), m="far", bicim=12.0, kal=0.009, nu=6, nv=4),
            dict(tur="dikey_cubuk", x=[sx * a for sx in (-1, 1) for a in (0.43, 0.48, 0.53, 0.58, 0.63, 0.68)], z0=0.68, z1=0.8,
                 kal=0.004, m="far_ic", kalkik=0.011, lod0=True),
            dict(x=0.0, z=0.74, e=(0.74, 0.16), m="izgara", k="krom", bicim=12.0, kal=0.007, cift=False, nu=8, nv=4),
            dict(tur="cubuk", z=[0.705, 0.74, 0.775], x0=-0.35, x1=0.35, kal=0.012, m="siyah_parlak", kalkik=0.01),
            dict(x=0.0, z=0.74, e=(0.07, 0.07), m="krom", bicim=2.0, kal=0.016, cift=False, nu=6, nv=6),
            dict(tur="tampon", z=0.44, h=0.15, m="siyah", kalkik=0.035, sar=0.32),
            dict(tur="cubuk", z=[0.44], x0=-0.7, x1=0.7, kal=0.012, m="siyah_parlak", kalkik=0.038, lod0=True),
            dict(x=0.62, z=0.44, e=(0.13, 0.07), m="sinyal", k="siyah", bicim=8.0, kal=0.04, nu=4, nv=2),
        ] + plaka(0.44, kal=0.04),
        arka_yuz=[
            dict(x=0.5, z=0.8, e=(0.46, 0.17), m="stop", k="siyah", bicim=12.0, kal=0.008, yan=0.2),
            dict(x=0.66, z=0.8, e=(0.12, 0.15), m="sinyal", bicim=12.0, kal=0.0105, nu=4, nv=4, lod0=True),
            dict(x=0.36, z=0.8, e=(0.1, 0.15), m="far", bicim=12.0, kal=0.0105, nu=4, nv=4, lod0=True),
            dict(tur="cubuk", z=[0.76, 0.8, 0.84], x0=-0.72, x1=-0.3, kal=0.004, m="stop_koyu", kalkik=0.012, lod0=True),
            dict(tur="cubuk", z=[0.76, 0.8, 0.84], x0=0.3, x1=0.72, kal=0.004, m="stop_koyu", kalkik=0.012, lod0=True),
            dict(tur="tampon", z=0.44, h=0.15, m="siyah", kalkik=0.035, sar=0.3),
            dict(x=0.0, z=0.93, e=(0.05, 0.03), m="krom", bicim=3.0, kal=0.012, cift=False, nu=4, nv=2, lod0=True),
        ] + plaka_arka(0.8),
    )


# ------------------------------------------------------------------ Dobla (hafif ticari, Doblo esinli)
def dobla():
    L, W = 4.16, 1.72
    return model(
        L, W, 1.82, 0.305, 0.8, 0.79,
        ust=[(0, 1.66), (0.02, 1.76), (0.08, 1.81), (0.2, 1.82), (2.6, 1.82), (2.78, 1.78), (3.28, 1.13), (3.4, 1.1), (3.85, 1.03),
             (4.07, 0.96), (4.16, 0.84)],
        alt=[(0, 0.42), (0.02, 0.32), (0.08, 0.29), (4.08, 0.29), (4.14, 0.33), (4.16, 0.42)],
        kemer=[(0, 1.1), (3.3, 1.06), (4.16, 0.98)],
        gen=[(0, 0.97), (0.03, 1.0), (3.95, 1.0), (4.1, 0.95), (4.16, 0.87)],
        tavan=[(0, 0.94), (2.6, 0.93), (3.3, 0.96), (4.16, 0.9)],
        teker_gen=0.19, omuz_r=0.03, tavan_r=0.06, sis=0.008, egim=0.03, alt_r=0.06,
        yan_cam=(0.16, 3.27), b_direk=[2.38, 1.18], on_cam=(2.76, 3.3), arka_cam=(0.0, 0.01),
        kapi_cizgi=[0.12, 1.24, 2.4, 3.26], kol_u=[2.28, 2.52], ayna_u=3.2, kemer_y=1.05,
        kaput=(3.38, 4.08), jant="celik", jant_oran=0.6, mars_malz="jant_koyu", kemer_kaplama=False,
        on_yuz=[
            dict(x=0.56, z=0.87, e=(0.38, 0.26), sekil=[(-1, -0.55), (0.2, -1), (1, -0.55), (1, 0.55), (0.55, 1), (-0.6, 0.35)],
                 m="far_lens", k="siyah", kal=0.008, yan=0.35),
            dict(x=0.53, z=0.85, e=(0.09, 0.09), m="far_ic", bicim=2.0, kal=0.0125, yan=0.35, nu=6, nv=6, lod0=True),
            dict(x=0.66, z=0.9, e=(0.1, 0.1), m="far_ic", bicim=2.0, kal=0.0125, yan=0.35, nu=6, nv=6, lod0=True),
            dict(x=0.7, z=0.8, e=(0.1, 0.05), m="sinyal", bicim=4.0, kal=0.011, yan=0.35, nu=4, nv=2, lod0=True),
            dict(x=0.0, z=0.86, e=(0.5, 0.13), m="izgara", k="krom_koyu", bicim=3.0, kal=0.007, cift=False, nu=10, nv=4),
            dict(tur="cubuk", z=[0.86], x0=-0.22, x1=0.22, kal=0.018, m="krom", kalkik=0.012),
            dict(x=0.0, z=0.86, e=(0.08, 0.08), m="krom", bicim=2.0, kal=0.02, cift=False, nu=6, nv=6, lod0=True),
            dict(tur="tampon", z=0.49, h=0.3, m="jant_koyu", kalkik=0.035, sar=0.45),
            dict(x=0.0, z=0.42, e=(0.72, 0.08), m="izgara", k="siyah", bicim=6.0, kal=0.04, cift=False, nu=10, nv=2),
            dict(x=0.62, z=0.43, e=(0.1, 0.07), m="far_ic", k="siyah", bicim=2.5, kal=0.04, nu=4, nv=4),
        ] + plaka(0.55, kal=0.04),
        arka_yuz=[
            dict(x=0.74, z=1.0, e=(0.17, 0.46), m="stop", k="siyah", bicim=6.0, kal=0.008, yan=0.3),
            dict(x=0.79, z=0.86, e=(0.1, 0.09), m="sinyal", bicim=6.0, kal=0.0105, yan=0.3, nu=4, nv=4, lod0=True),
            dict(x=0.79, z=1.14, e=(0.1, 0.08), m="far", bicim=6.0, kal=0.0105, yan=0.3, nu=4, nv=4, lod0=True),
            dict(x=0.37, z=1.38, e=(0.58, 0.52), m="siyah_parlak", k="siyah", bicim=10.0, kal=0.006, nu=6, nv=6),
            dict(tur="dikey_cubuk", x=[0.0], z0=0.5, z1=1.76, kal=0.008, m="siyah", kalkik=0.004),
            dict(x=0.06, z=1.02, e=(0.04, 0.12), m="krom", bicim=6.0, kal=0.014, nu=2, nv=4, lod0=True),
            dict(tur="tampon", z=0.48, h=0.22, m="jant_koyu", kalkik=0.035, sar=0.3),
        ] + plaka_arka(0.74),
    )


# ------------------------------------------------------------------ Klio (küçük hatchback, 2000'ler)
def klio():
    L, W = 3.81, 1.64
    return model(
        L, W, 1.42, 0.3, 0.76, 0.58,
        ust=[(0, 0.88), (0.015, 0.98), (0.06, 1.06), (0.15, 1.17), (0.35, 1.31), (0.6, 1.38), (1.1, 1.415), (1.75, 1.42), (1.95, 1.4),
             (2.7, 0.97), (2.85, 0.93), (3.3, 0.86), (3.62, 0.8), (3.77, 0.72), (3.81, 0.64)],
        alt=[(0, 0.38), (0.02, 0.27), (0.08, 0.22), (3.7, 0.22), (3.79, 0.27), (3.81, 0.36)],
        kemer=[(0, 0.97), (0.5, 0.96), (2.7, 0.89), (3.81, 0.8)],
        gen=[(0, 0.9), (0.03, 0.97), (0.12, 1.0), (3.55, 1.0), (3.72, 0.95), (3.81, 0.84)],
        tavan=[(0, 0.88), (0.12, 0.86), (0.45, 0.76), (1.9, 0.75), (2.72, 0.9), (3.81, 0.84)],
        teker_gen=0.19, omuz_r=0.035, tavan_r=0.06, sis=0.02, egim=0.05, alt_r=0.09,
        yan_cam=(0.5, 2.67), b_direk=[1.62, 0.82], on_cam=(1.97, 2.7), arka_cam=(0.1, 0.46),
        kapi_cizgi=[0.86, 1.66, 2.68], kol_u=[1.1, 1.95], ayna_u=2.66, kemer_y=0.91,
        kaput=(2.77, 3.72), jant="bes", jant_oran=0.64,
        on_yuz=[
            dict(x=0.5, z=0.735, e=(0.46, 0.21), sekil=[(-1, -0.55), (-0.4, -1), (0.5, -0.9), (1, -0.3), (1, 0.6), (0.6, 1), (-0.2, 0.45),
                                                       (-1, -0.05)], m="far_lens", k="siyah", kal=0.008, yan=0.55),
            dict(x=0.46, z=0.72, e=(0.09, 0.09), m="far_ic", bicim=2.0, kal=0.0125, yan=0.55, nu=6, nv=6, lod0=True),
            dict(x=0.6, z=0.75, e=(0.09, 0.09), m="far_ic", bicim=2.0, kal=0.0125, yan=0.55, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.7, e=(0.36, 0.08), m="izgara", k="krom", bicim=3.0, kal=0.007, cift=False, nu=10, nv=4),
            dict(x=0.0, z=0.71, e=(0.08, 0.08), m="krom", bicim=2.0, kal=0.017, cift=False, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.4, e=(0.6, 0.14), sekil=[(-0.8, -1), (0.8, -1), (1, 1), (-1, 1)], m="izgara", k="siyah", cift=False,
                 kal=0.007, nu=10, nv=4),
            dict(x=0.52, z=0.38, e=(0.11, 0.08), m="far_ic", k="siyah", bicim=2.5, kal=0.007, nu=6, nv=4),
            dict(tur="tampon", z=0.54, h=0.035, m="siyah", kalkik=0.008, sar=0.25),
        ] + plaka(0.55, kal=0.012),
        arka_yuz=[
            dict(x=0.6, z=0.86, e=(0.2, 0.32), sekil=[(-1, -1), (1, -1), (1, 0.75), (0.45, 1), (-0.8, 0.55)], m="stop", k="siyah",
                 kal=0.008, yan=0.5),
            dict(x=0.6, z=0.8, e=(0.08, 0.06), m="far", bicim=3.0, kal=0.0105, yan=0.5, nu=4, nv=4, lod0=True),
            dict(x=0.62, z=0.9, e=(0.08, 0.06), m="sinyal", bicim=3.0, kal=0.0105, yan=0.5, nu=4, nv=4, lod0=True),
            dict(tur="tampon", z=0.46, h=0.05, m="siyah", kalkik=0.012, sar=0.3),
            dict(x=0.0, z=0.95, e=(0.06, 0.06), m="krom", bicim=2.0, kal=0.014, cift=False, nu=6, nv=6, lod0=True),
        ] + plaka_arka(0.78),
    )


# ------------------------------------------------------------------ Korolla (2000'lerin sonu sedan)
def korolla():
    L, W = 4.54, 1.76
    return model(
        L, W, 1.47, 0.315, 0.93, 1.01,
        ust=[(0, 0.92), (0.015, 1.0), (0.06, 1.05), (0.8, 1.07), (0.9, 1.1), (1.45, 1.42), (1.8, 1.47), (2.5, 1.465), (2.75, 1.43),
             (3.4, 1.0), (3.6, 0.96), (4.15, 0.89), (4.42, 0.83), (4.51, 0.77), (4.54, 0.7)],
        alt=[(0, 0.34), (0.015, 0.26), (0.08, 0.2), (4.4, 0.2), (4.52, 0.26), (4.54, 0.32)],
        kemer=[(0, 1.0), (0.9, 1.0), (2.2, 0.97), (3.4, 0.93), (4.54, 0.85)],
        gen=[(0, 0.88), (0.02, 0.96), (0.1, 1.0), (4.3, 1.0), (4.47, 0.95), (4.54, 0.84)],
        tavan=[(0, 0.86), (0.9, 0.86), (1.5, 0.76), (2.5, 0.75), (3.4, 0.9), (4.54, 0.84)],
        teker_gen=0.2, omuz_r=0.03, tavan_r=0.055, sis=0.015, egim=0.05,
        yan_cam=(1.1, 3.37), b_direk=[2.25, 1.3], on_cam=(2.75, 3.4), arka_cam=(0.9, 1.45),
        kapi_cizgi=[1.2, 2.25, 3.35], kol_u=[1.6, 2.7], ayna_u=3.33, kemer_y=0.95,
        kaput=(3.45, 4.47), bagaj=(0.08, 0.88), jant="cift", jant_oran=0.66,
        on_yuz=[
            dict(x=0.56, z=0.735, e=(0.5, 0.17), sekil="ince_cekik", m="far_lens", k="siyah", kal=0.008, yan=0.6),
            dict(x=0.52, z=0.735, e=(0.1, 0.1), m="far_ic", bicim=2.0, kal=0.0125, yan=0.6, nu=6, nv=6, lod0=True),
            dict(x=0.66, z=0.75, e=(0.08, 0.08), m="far_ic", bicim=2.0, kal=0.0125, yan=0.6, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.72, e=(0.6, 0.09), sekil=[(-0.8, -1), (0.8, -1), (1, 1), (-1, 1)], m="izgara", k="krom", cift=False,
                 kal=0.007, nu=10, nv=4),
            dict(tur="cubuk", z=[0.73], x0=-0.27, x1=0.27, kal=0.018, m="krom", kalkik=0.012),
            dict(x=0.0, z=0.73, e=(0.09, 0.065), m="krom", bicim=2.0, kal=0.02, cift=False, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.42, e=(0.8, 0.18), sekil=[(-0.75, -1), (0.75, -1), (1, 1), (-1, 1)], m="izgara", k="siyah", cift=False,
                 kal=0.007, nu=10, nv=4),
            dict(tur="cubuk", z=[0.42], x0=-0.32, x1=0.32, kal=0.01, m="siyah_parlak", kalkik=0.012, lod0=True),
            dict(x=0.63, z=0.4, e=(0.12, 0.08), m="far_ic", k="siyah", bicim=2.5, kal=0.007, nu=6, nv=4),
        ] + plaka(0.58, kal=0.01),
        arka_yuz=[
            dict(x=0.6, z=0.93, e=(0.42, 0.14), sekil=[(-1, -1), (1, -0.55), (1, 1), (-1, 0.6)], m="stop", k="stop_koyu",
                 kal=0.008, yan=0.4),
            dict(x=0.5, z=0.91, e=(0.16, 0.035), m="far", bicim=6.0, kal=0.0105, yan=0.4, nu=4, nv=2, lod0=True),
            dict(x=0.0, z=0.91, e=(0.5, 0.035), m="krom", bicim=8.0, kal=0.01, cift=False, nu=8, nv=2),
            dict(x=0.62, z=0.45, e=(0.1, 0.035), m="stop_koyu", bicim=6.0, kal=0.008, nu=4, nv=2, lod0=True),
            dict(tur="tampon", z=0.31, h=0.06, m="siyah", kalkik=0.008, sar=0.3),
        ] + plaka_arka(0.78),
    )


# ------------------------------------------------------------------ Gulf (2000'lerin ortası hatchback)
def gulf():
    L, W = 4.2, 1.76
    return model(
        L, W, 1.48, 0.315, 0.88, 0.74,
        ust=[(0, 0.93), (0.015, 1.02), (0.06, 1.07), (0.2, 1.1), (0.45, 1.4), (0.65, 1.47), (1.95, 1.47), (2.15, 1.44), (2.85, 0.99),
             (3.05, 0.94), (3.7, 0.86), (4.08, 0.8), (4.18, 0.74), (4.2, 0.66)],
        alt=[(0, 0.36), (0.015, 0.27), (0.08, 0.21), (4.08, 0.21), (4.18, 0.27), (4.2, 0.34)],
        kemer=[(0, 1.0), (0.6, 0.99), (2.85, 0.92), (4.2, 0.84)],
        gen=[(0, 0.9), (0.03, 0.97), (0.12, 1.0), (3.95, 1.0), (4.12, 0.95), (4.2, 0.85)],
        tavan=[(0, 0.88), (0.2, 0.87), (0.5, 0.77), (1.95, 0.76), (2.85, 0.9), (4.2, 0.85)],
        teker_gen=0.205, omuz_r=0.03, tavan_r=0.055, sis=0.012, egim=0.05,
        yan_cam=(0.95, 2.82), b_direk=[1.85], on_cam=(2.15, 2.85), arka_cam=(0.2, 0.47),
        kapi_cizgi=[0.95, 1.85, 2.8], kol_u=[1.3, 2.2], ayna_u=2.79, kemer_y=0.95,
        kaput=(2.9, 4.1), jant="cok", jant_oran=0.66,
        on_yuz=[
            dict(x=0.55, z=0.745, e=(0.46, 0.18), sekil="yamuk", m="far_lens", k="siyah", kal=0.008, yan=0.5),
            dict(x=0.48, z=0.745, e=(0.09, 0.09), m="far_ic", bicim=2.0, kal=0.0125, yan=0.5, nu=6, nv=6, lod0=True),
            dict(x=0.62, z=0.745, e=(0.1, 0.1), m="far_ic", bicim=2.0, kal=0.0125, yan=0.5, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.74, e=(0.56, 0.13), m="izgara", k="krom", bicim=5.0, kal=0.007, cift=False, nu=10, nv=4),
            dict(tur="cubuk", z=[0.715, 0.765], x0=-0.25, x1=0.25, kal=0.01, m="krom_koyu", kalkik=0.011, lod0=True),
            dict(x=0.0, z=0.745, e=(0.1, 0.1), m="krom", bicim=2.0, kal=0.02, cift=False, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.43, e=(0.9, 0.14), m="izgara", k="siyah", bicim=6.0, kal=0.007, cift=False, nu=10, nv=4),
            dict(x=0.66, z=0.42, e=(0.11, 0.08), m="far_ic", k="siyah", bicim=2.5, kal=0.007, nu=6, nv=4),
        ] + plaka(0.585, kal=0.01),
        arka_yuz=[
            dict(x=0.6, z=0.93, e=(0.4, 0.17), m="stop", k="stop_koyu", bicim=4.0, kal=0.008, yan=0.45),
            dict(x=0.54, z=0.93, e=(0.08, 0.08), m="stop_koyu", bicim=2.0, kal=0.0105, yan=0.45, nu=6, nv=6, lod0=True),
            dict(x=0.68, z=0.93, e=(0.08, 0.08), m="stop_koyu", bicim=2.0, kal=0.0105, yan=0.45, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.95, e=(0.1, 0.1), m="krom", bicim=2.0, kal=0.014, cift=False, nu=6, nv=6, lod0=True),
            dict(tur="tampon", z=0.33, h=0.05, m="siyah", kalkik=0.008, sar=0.3),
        ] + plaka_arka(0.78),
    )



def _trapez(ust=0.8):
    """Alt kenarı geniş, üst kenarı 'ust' oranında yamuk (ızgara)."""
    return [(-1, -1), (1, -1), (ust, 1), (-ust, 1)]


def _trapez_ters(alt=0.8):
    return [(-alt, -1), (alt, -1), (1, 1), (-1, 1)]


def _sedan_govde(L, W, H, R, on, arka, cam_on, cam_ust, cam_arka, bagaj_z=1.07, kaput_z=0.95, burun_z=0.78, kemer_a=0.99,
                 kemer_o=0.84, **kw):
    """Üç kutu sedan profili. cam_on: ön cam alt d, cam_ust: (tavan başı d, tavan sonu d), cam_arka: arka cam alt d."""
    t0, t1 = cam_ust
    ust = [(0, bagaj_z - 0.13), (0.015, bagaj_z - 0.05), (0.06, bagaj_z - 0.01), (cam_arka - 0.05, bagaj_z), (cam_arka + 0.07, bagaj_z + 0.03),
           (t0 - 0.12, H - 0.05), (t0 + 0.15, H), (t1 - 0.15, H - 0.005), (t1 + 0.05, H - 0.04), (cam_on, kaput_z + 0.04),
           (cam_on + 0.2, kaput_z), (L - 0.45, burun_z + 0.08), (L - 0.12, burun_z + 0.02), (L - 0.03, burun_z - 0.05), (L, burun_z - 0.12)]
    alt = [(0, 0.34), (0.015, 0.26), (0.08, 0.2), (L - 0.14, 0.2), (L - 0.02, 0.26), (L, 0.32)]
    kemer = [(0, kemer_a), (cam_arka + 0.1, kemer_a), (cam_on, kemer_o + 0.08), (L, kemer_o)]
    gen = [(0, 0.9), (0.02, 0.97), (0.1, 1.0), (L - 0.27, 1.0), (L - 0.07, 0.96), (L, 0.86)]
    tavan = [(0, 0.88), (cam_arka, 0.87), (t0, 0.77), (t1, 0.76), (cam_on, 0.9), (L, 0.86)]
    return dict(L=L, W=W, H=H, R=R, on_ask=on, arka_ask=arka, ust=ust, alt=alt, kemer=kemer, gen=gen, tavan=tavan)


# ------------------------------------------------------------------ Pasat (2010'lar orta-üst sedan)
def pasat():
    L, W = 4.77, 1.82
    g = _sedan_govde(L, W, 1.47, 0.32, 0.92, 1.14, cam_on=3.6, cam_ust=(1.8, 2.85), cam_arka=1.02, bagaj_z=1.07, kaput_z=0.96,
                     burun_z=0.8)
    return model(**g,
        teker_gen=0.215, omuz_r=0.03, tavan_r=0.055, sis=0.01, egim=0.05, kirisim=0.65,
        yan_cam=(1.2, 3.57), b_direk=[2.45, 1.36], on_cam=(2.9, 3.6), arka_cam=(1.02, 1.68),
        kapi_cizgi=[1.3, 2.45, 3.55], kol_u=[1.75, 2.9], ayna_u=3.5, kemer_y=0.95,
        kaput=(3.65, 4.68), bagaj=(0.08, 0.98), jant="cift", jant_oran=0.68, egzoz=[1],
        on_yuz=[
            dict(x=0.6, z=0.745, e=(0.42, 0.15), sekil="yamuk", m="far_lens", k="siyah", kal=0.008, yan=0.45),
            dict(x=0.55, z=0.75, e=(0.09, 0.09), m="far_ic", bicim=2.0, kal=0.0125, yan=0.45, nu=6, nv=6, lod0=True),
            dict(x=0.67, z=0.75, e=(0.08, 0.08), m="far_ic", bicim=2.0, kal=0.0125, yan=0.45, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.745, e=(0.74, 0.14), m="izgara", k="krom", bicim=10.0, kal=0.007, cift=False, nu=10, nv=4),
            dict(tur="cubuk", z=[0.705, 0.745, 0.785], x0=-0.36, x1=0.36, kal=0.013, m="krom", kalkik=0.011),
            dict(x=0.0, z=0.745, e=(0.1, 0.1), m="krom", bicim=2.0, kal=0.02, cift=False, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.42, e=(0.72, 0.1), m="izgara", k="siyah", bicim=8.0, kal=0.007, cift=False, nu=10, nv=2),
            dict(x=0.66, z=0.42, e=(0.15, 0.06), m="far_ic", k="krom", bicim=6.0, kal=0.007, nu=4, nv=2),
        ] + plaka(0.57, kal=0.01),
        arka_yuz=[
            dict(x=0.62, z=0.95, e=(0.42, 0.15), sekil=[(-1, -1), (1, -1), (1, 1), (-1, 0.45)], m="stop", k="stop_koyu", kal=0.008, yan=0.4),
            dict(x=0.6, z=0.93, e=(0.3, 0.03), m="stop_koyu", bicim=8.0, kal=0.0098, yan=0.4, nu=6, nv=2, lod0=True),
            dict(x=0.0, z=0.86, e=(0.62, 0.03), m="krom", bicim=8.0, kal=0.01, cift=False, nu=8, nv=2),
            dict(tur="tampon", z=0.32, h=0.06, m="siyah", kalkik=0.008, sar=0.3),
        ] + plaka_arka(0.74),
    )


# ------------------------------------------------------------------ Bavyera 5 (uzun kaputlu lüks sedan)
def bavyera():
    L, W = 4.9, 1.86
    g = _sedan_govde(L, W, 1.46, 0.34, 0.83, 1.1, cam_on=3.52, cam_ust=(1.78, 2.82), cam_arka=1.02, bagaj_z=1.07, kaput_z=0.95,
                     burun_z=0.78, kemer_o=0.82)
    return model(**g,
        teker_gen=0.235, omuz_r=0.03, tavan_r=0.06, sis=0.014, egim=0.06, kirisim=0.62,
        yan_cam=(1.2, 3.49), b_direk=[2.48, 1.34], on_cam=(2.88, 3.52), arka_cam=(1.02, 1.66),
        kapi_cizgi=[1.3, 2.48, 3.47], kol_u=[1.8, 2.95], ayna_u=3.42, kemer_y=0.94,
        kaput=(3.58, 4.8), bagaj=(0.08, 0.98), jant="cok", jant_oran=0.7, egzoz=[-1, 1],
        on_yuz=[
            dict(x=0.56, z=0.76, e=(0.46, 0.15), sekil="ince_cekik", m="far_lens", k="siyah", kal=0.008, yan=0.55),
            dict(x=0.5, z=0.765, e=(0.1, 0.1), m="far_ic", bicim=2.0, kal=0.0125, yan=0.55, nu=6, nv=6, lod0=True),
            dict(x=0.65, z=0.765, e=(0.1, 0.1), m="far_ic", bicim=2.0, kal=0.0125, yan=0.55, nu=6, nv=6, lod0=True),
            dict(x=0.115, z=0.735, e=(0.19, 0.14), m="izgara", k="krom", bicim=4.0, kal=0.007, nu=6, nv=4),
            dict(tur="dikey_cubuk", x=[-0.17, -0.13, -0.09, -0.05, 0.05, 0.09, 0.13, 0.17], z0=0.68, z1=0.79, kal=0.008, m="krom",
                 kalkik=0.01, lod0=True),
            dict(x=0.0, z=0.42, e=(0.94, 0.12), m="izgara", k="siyah", bicim=6.0, kal=0.007, cift=False, nu=10, nv=2),
            dict(x=0.68, z=0.43, e=(0.12, 0.05), m="far_ic", k="siyah", bicim=6.0, kal=0.007, nu=4, nv=2),
        ] + plaka(0.57, kal=0.01),
        arka_yuz=[
            dict(x=0.62, z=0.95, e=(0.44, 0.15), sekil=[(-1, -1), (0.3, -1), (1, -0.3), (1, 1), (-1, 1)], m="stop", k="stop_koyu",
                 kal=0.008, yan=0.45),
            dict(x=0.62, z=0.95, e=(0.32, 0.025), m="stop_koyu", bicim=8.0, kal=0.0098, yan=0.45, nu=6, nv=2, lod0=True),
            dict(tur="tampon", z=0.3, h=0.07, m="siyah", kalkik=0.008, sar=0.3),
        ] + plaka_arka(0.8),
    )


# ------------------------------------------------------------------ Mersedez E (çift farlı lüks sedan)
def mersedez():
    L, W = 4.87, 1.85
    g = _sedan_govde(L, W, 1.47, 0.335, 0.84, 1.16, cam_on=3.5, cam_ust=(1.8, 2.82), cam_arka=1.06, bagaj_z=1.09, kaput_z=0.97,
                     burun_z=0.82, kemer_o=0.85)
    return model(**g,
        teker_gen=0.23, omuz_r=0.025, tavan_r=0.06, sis=0.01, egim=0.05, kirisim=0.68,
        yan_cam=(1.24, 3.47), b_direk=[2.48, 1.38], on_cam=(2.88, 3.5), arka_cam=(1.06, 1.68),
        kapi_cizgi=[1.34, 2.48, 3.45], kol_u=[1.8, 2.95], ayna_u=3.4, kemer_y=0.97,
        kaput=(3.56, 4.78), bagaj=(0.08, 1.02), jant="bes", jant_oran=0.7, egzoz=[-1, 1],
        on_yuz=[
            dict(x=0.58, z=0.77, e=(0.44, 0.17), m="far_lens", k="siyah", bicim=5.0, kal=0.008, yan=0.45),
            dict(x=0.49, z=0.77, e=(0.15, 0.13), m="far_ic", bicim=3.0, kal=0.0125, yan=0.45, nu=6, nv=6, lod0=True),
            dict(x=0.67, z=0.77, e=(0.17, 0.14), m="far_ic", bicim=3.0, kal=0.0125, yan=0.45, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.74, e=(0.58, 0.2), sekil=_trapez(0.86), m="izgara", k="krom", kal=0.008, cift=False, nu=10, nv=6),
            dict(tur="cubuk", z=[0.69, 0.74, 0.79], x0=-0.27, x1=0.27, kal=0.016, m="krom", kalkik=0.012),
            dict(x=0.0, z=0.74, e=(0.15, 0.15), m="krom", bicim=2.0, kal=0.026, cift=False, nu=8, nv=8),
            dict(x=0.0, z=0.43, e=(0.8, 0.12), m="izgara", k="siyah", bicim=6.0, kal=0.007, cift=False, nu=10, nv=2),
            dict(x=0.64, z=0.47, e=(0.16, 0.03), m="lamba", bicim=8.0, kal=0.008, nu=4, nv=2),
        ] + plaka(0.58, kal=0.01),
        arka_yuz=[
            dict(x=0.6, z=0.95, e=(0.46, 0.16), m="stop", k="stop_koyu", bicim=6.0, kal=0.008, yan=0.45),
            dict(x=0.52, z=0.93, e=(0.14, 0.05), m="far", bicim=6.0, kal=0.0098, yan=0.45, nu=4, nv=2, lod0=True),
            dict(x=0.0, z=0.86, e=(0.66, 0.03), m="krom", bicim=8.0, kal=0.01, cift=False, nu=8, nv=2),
            dict(tur="tampon", z=0.32, h=0.06, m="siyah", kalkik=0.008, sar=0.3),
        ] + plaka_arka(0.76),
    )


# ------------------------------------------------------------------ Oudi A6 (tek parça büyük ızgaralı lüks sedan)
def oudi():
    L, W = 4.93, 1.87
    g = _sedan_govde(L, W, 1.46, 0.34, 0.92, 1.1, cam_on=3.55, cam_ust=(1.82, 2.86), cam_arka=1.04, bagaj_z=1.06, kaput_z=0.96,
                     burun_z=0.8, kemer_o=0.84)
    return model(**g,
        teker_gen=0.235, omuz_r=0.025, tavan_r=0.055, sis=0.008, egim=0.05, kirisim=0.66,
        yan_cam=(1.22, 3.52), b_direk=[2.5, 1.36], on_cam=(2.92, 3.55), arka_cam=(1.04, 1.7),
        kapi_cizgi=[1.32, 2.5, 3.5], kol_u=[1.8, 2.95], ayna_u=3.45, kemer_y=0.95,
        kaput=(3.6, 4.85), bagaj=(0.08, 1.0), jant="y", jant_oran=0.7, egzoz=[-1, 1],
        on_yuz=[
            dict(x=0.6, z=0.77, e=(0.44, 0.13), sekil="ok", m="far_lens", k="siyah", kal=0.008, yan=0.55),
            dict(x=0.58, z=0.73, e=(0.34, 0.018), m="lamba", bicim=8.0, kal=0.0092, yan=0.55, nu=8, nv=2, lod0=True),
            dict(x=0.0, z=0.6, e=(0.62, 0.38), sekil="altigen", m="izgara", k="krom", kal=0.008, cift=False, nu=10, nv=8),
            dict(tur="cubuk", z=[0.48, 0.54, 0.6, 0.66, 0.72], x0=-0.27, x1=0.27, kal=0.01, m="krom_koyu", kalkik=0.011, lod0=True),
            dict(x=0.64, z=0.43, e=(0.2, 0.11), sekil="yamuk_ters", m="izgara", k="siyah", kal=0.007, nu=6, nv=4),
        ] + plaka(0.5, kal=0.014),
        arka_yuz=[
            dict(x=0.6, z=0.95, e=(0.42, 0.13), sekil=[(-1, -1), (1, -0.6), (1, 1), (-1, 1)], m="stop", k="stop_koyu", kal=0.008, yan=0.4),
            dict(x=0.6, z=0.96, e=(0.32, 0.02), m="stop_koyu", bicim=8.0, kal=0.0098, yan=0.4, nu=6, nv=2, lod0=True),
            dict(x=0.0, z=0.9, e=(0.6, 0.025), m="krom", bicim=8.0, kal=0.01, cift=False, nu=8, nv=2),
            dict(tur="tampon", z=0.31, h=0.08, m="siyah", kalkik=0.01, sar=0.3),
        ] + plaka_arka(0.76),
    )


# ------------------------------------------------------------------ SUV (2010'ların kompakt SUV'u)
def suv():
    L, W = 4.57, 1.85
    return model(
        L, W, 1.67, 0.36, 0.91, 1.0,
        ust=[(0, 1.05), (0.015, 1.15), (0.06, 1.22), (0.15, 1.32), (0.4, 1.6), (0.6, 1.67), (2.5, 1.665), (2.75, 1.62), (3.45, 1.13),
             (3.65, 1.09), (4.2, 1.03), (4.48, 0.96), (4.55, 0.88), (4.57, 0.8)],
        alt=[(0, 0.46), (0.02, 0.36), (0.1, 0.32), (4.45, 0.32), (4.55, 0.38), (4.57, 0.46)],
        kemer=[(0, 1.13), (0.6, 1.12), (3.45, 1.05), (4.57, 0.97)],
        gen=[(0, 0.92), (0.03, 0.98), (0.12, 1.0), (4.35, 1.0), (4.5, 0.96), (4.57, 0.88)],
        tavan=[(0, 0.86), (0.15, 0.85), (0.5, 0.8), (2.5, 0.79), (3.45, 0.91), (4.57, 0.88)],
        teker_gen=0.235, omuz_r=0.035, tavan_r=0.07, sis=0.015, egim=0.05, alt_r=0.08,
        yan_cam=(0.47, 3.42), b_direk=[2.2, 1.1], on_cam=(2.75, 3.45), arka_cam=(0.15, 0.45),
        kapi_cizgi=[1.15, 2.25, 3.4], kol_u=[1.6, 2.7], ayna_u=3.35, kemer_y=1.08,
        kaput=(3.5, 4.48), jant="y", jant_oran=0.66, kemer_kaplama=True, tavan_bari=True, mars_gen=0.1,
        on_yuz=[
            dict(x=0.6, z=0.93, e=(0.44, 0.14), sekil="ince_cekik", m="far_lens", k="siyah", kal=0.008, yan=0.55),
            dict(x=0.56, z=0.935, e=(0.09, 0.09), m="far_ic", bicim=2.0, kal=0.0125, yan=0.55, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.93, e=(0.5, 0.08), m="izgara", k="krom", bicim=6.0, kal=0.007, cift=False, nu=10, nv=2),
            dict(x=0.0, z=0.93, e=(0.09, 0.07), m="krom", bicim=2.0, kal=0.018, cift=False, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.62, e=(0.82, 0.24), sekil=_trapez_ters(0.82), m="izgara", k="siyah", cift=False, kal=0.008, nu=10, nv=4),
            dict(tur="cubuk", z=[0.58, 0.66], x0=-0.33, x1=0.33, kal=0.012, m="krom_koyu", kalkik=0.012, lod0=True),
            dict(x=0.72, z=0.58, e=(0.1, 0.07), m="far_ic", k="siyah", bicim=2.5, kal=0.008, nu=4, nv=4),
            dict(x=0.0, z=0.41, e=(0.7, 0.07), m="metal", bicim=8.0, kal=0.012, cift=False, nu=8, nv=2),
            dict(tur="tampon", z=0.44, h=0.12, m="siyah", kalkik=0.02, sar=0.42),
        ] + plaka(0.62, kal=0.014),
        arka_yuz=[
            dict(x=0.68, z=1.1, e=(0.28, 0.18), sekil=[(-1, -1), (1, -1), (1, 1), (-1, 0.4)], m="stop", k="stop_koyu", kal=0.008, yan=0.5),
            dict(x=0.0, z=1.0, e=(0.7, 0.03), m="krom", bicim=8.0, kal=0.01, cift=False, nu=8, nv=2),
            dict(tur="tampon", z=0.52, h=0.22, m="siyah", kalkik=0.02, sar=0.35),
            dict(x=0.0, z=0.47, e=(0.6, 0.06), m="metal", bicim=8.0, kal=0.025, cift=False, nu=8, nv=2),
        ] + plaka_arka(0.86),
    )


# ------------------------------------------------------------------ Rober (köşeli büyük lüks arazi aracı)
def rober():
    L, W = 4.97, 1.96
    return model(
        L, W, 1.86, 0.38, 0.92, 1.17,
        ust=[(0, 1.24), (0.01, 1.5), (0.04, 1.72), (0.12, 1.83), (0.3, 1.86), (2.9, 1.86), (3.05, 1.83), (3.6, 1.29), (3.75, 1.25),
             (4.6, 1.21), (4.9, 1.17), (4.97, 1.07)],
        alt=[(0, 0.5), (0.02, 0.4), (0.1, 0.36), (4.85, 0.36), (4.95, 0.42), (4.97, 0.5)],
        kemer=[(0, 1.2), (4.97, 1.16)],
        gen=[(0, 0.96), (0.02, 0.99), (0.08, 1.0), (4.9, 1.0), (4.97, 0.96)],
        tavan=[(0, 0.9), (0.3, 0.88), (3.0, 0.88), (3.6, 0.95), (4.97, 0.95)],
        teker_gen=0.25, omuz_r=0.02, tavan_r=0.05, sis=0.0, egim=0.012, alt_r=0.05,
        yan_cam=(0.26, 3.57), b_direk=[2.38, 1.22], on_cam=(3.05, 3.6), arka_cam=(0.04, 0.3), direk=0.012, tavan_renk="siyah",
        kapi_cizgi=[1.28, 2.4, 3.55], kol_u=[1.75, 2.95], ayna_u=3.5, kemer_y=1.16,
        kaput=(3.66, 4.9), jant="cok", jant_oran=0.68, mars_gen=0.08, egzoz=[-1, 1],
        on_yuz=[
            dict(x=0.66, z=1.08, e=(0.4, 0.16), m="far_lens", k="siyah", bicim=8.0, kal=0.008, yan=0.2),
            dict(x=0.58, z=1.08, e=(0.11, 0.11), m="far_ic", bicim=2.0, kal=0.0125, yan=0.2, nu=6, nv=6, lod0=True),
            dict(x=0.74, z=1.08, e=(0.11, 0.11), m="far_ic", bicim=2.0, kal=0.0125, yan=0.2, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=1.07, e=(0.84, 0.17), m="izgara", k="krom", bicim=10.0, kal=0.008, cift=False, nu=10, nv=4),
            dict(tur="cubuk", z=[1.03, 1.07, 1.11], x0=-0.4, x1=0.4, kal=0.008, m="krom_koyu", kalkik=0.011, lod0=True),
            dict(x=0.0, z=0.56, e=(0.94, 0.13), m="izgara", k="siyah", bicim=8.0, kal=0.008, cift=False, nu=10, nv=2),
            dict(x=0.74, z=0.56, e=(0.12, 0.07), m="far_ic", k="siyah", bicim=3.0, kal=0.009, nu=4, nv=4),
        ] + plaka(0.8, kal=0.01),
        arka_yuz=[
            dict(x=0.82, z=1.2, e=(0.2, 0.4), m="stop", k="siyah", bicim=8.0, kal=0.008, yan=0.25),
            dict(x=0.82, z=1.06, e=(0.16, 0.08), m="sinyal", bicim=8.0, kal=0.0098, yan=0.25, nu=4, nv=2, lod0=True),
            dict(tur="tampon", z=0.55, h=0.24, m="siyah", kalkik=0.02, sar=0.3),
        ] + plaka_arka(0.95),
    )


# ------------------------------------------------------------------ Porshe (arkadan motorlu klasik spor, yuvarlak farlar)
def porshe():
    L, W = 4.45, 1.81
    return model(
        L, W, 1.3, 0.335, 1.0, 1.1,
        ust=[(0, 0.7), (0.03, 0.8), (0.12, 0.9), (0.4, 1.0), (0.9, 1.13), (1.5, 1.26), (1.95, 1.3), (2.3, 1.27), (2.9, 0.9),
             (3.05, 0.86), (3.6, 0.77), (4.1, 0.68), (4.35, 0.6), (4.45, 0.52)],
        alt=[(0, 0.3), (0.03, 0.21), (0.12, 0.16), (4.3, 0.16), (4.43, 0.2), (4.45, 0.27)],
        kemer=[(0, 0.72), (0.35, 0.88), (0.9, 0.95), (1.5, 0.93), (2.9, 0.88), (3.2, 0.86), (3.5, 0.88), (3.9, 0.84), (4.25, 0.74),
               (4.45, 0.6)],
        gen=[(0, 0.74), (0.1, 0.86), (0.5, 0.97), (1.1, 1.0), (1.8, 0.95), (2.6, 0.92), (3.45, 0.95), (4.1, 0.9), (4.45, 0.78)],
        tavan=[(0, 0.66), (0.5, 0.66), (1.2, 0.64), (2.3, 0.64), (2.9, 0.84), (4.45, 0.78)],
        teker_gen=0.26, omuz_r=0.06, tavan_r=0.1, sis=0.02, egim=0.04, alt_r=0.07, camurluk=True, kabarik=0.03, kabarik_gen=1.6,
        yan_cam=(1.25, 2.85), b_direk=[1.74], on_cam=(2.32, 2.9), arka_cam=(0.7, 1.55),
        kapi_cizgi=[1.72, 2.86], kol_u=[2.0], ayna_u=2.8, kemer_y=0.88,
        kaput=None, bagaj=None, jant="cok", jant_oran=0.7, egzoz=[-1, 1], anten=False,
        on_yuz=[
            dict(x=0.6, z=0.74, e=(0.2, 0.22), m="far_lens", k="krom", bicim=2.2, kal=0.01, yan=0.15, dusey=0.6, nu=8, nv=8),
            dict(x=0.6, z=0.74, e=(0.09, 0.09), m="far_ic", bicim=2.0, kal=0.014, yan=0.15, dusey=0.6, nu=6, nv=6, lod0=True),
            dict(x=0.0, z=0.42, e=(0.44, 0.1), m="izgara", k="siyah", bicim=6.0, kal=0.007, cift=False, nu=8, nv=2),
            dict(x=0.6, z=0.4, e=(0.22, 0.1), m="izgara", k="siyah", bicim=5.0, kal=0.007, nu=6, nv=4),
            dict(x=0.62, z=0.52, e=(0.12, 0.035), m="lamba", bicim=6.0, kal=0.008, nu=4, nv=2),
        ] + plaka(0.55, kal=0.01),
        arka_yuz=[
            dict(x=0.0, z=0.63, e=(1.3, 0.07), m="stop", k="stop_koyu", bicim=10.0, kal=0.008, cift=False, nu=14, nv=2),
            dict(x=0.0, z=0.88, e=(0.4, 0.1), m="izgara", k="siyah", bicim=8.0, kal=0.006, cift=False, nu=8, nv=2, dusey=0.5),
            dict(tur="tampon", z=0.3, h=0.06, m="siyah", kalkik=0.008, sar=0.3),
        ] + plaka_arka(0.46),
    )


# ------------------------------------------------------------------ Vosvos (böcek: ayrı çamurluklar, yuvarlak farlar)
def vosvos():
    L, W = 4.08, 1.55
    return model(
        L, W, 1.5, 0.32, 0.8, 0.88,
        ust=[(0, 0.62), (0.03, 0.8), (0.15, 0.95), (0.4, 1.12), (0.8, 1.32), (1.3, 1.48), (1.75, 1.5), (2.15, 1.46), (2.55, 1.05),
             (2.7, 1.0), (3.3, 0.92), (3.8, 0.78), (4.0, 0.66), (4.08, 0.5)],
        alt=[(0, 0.36), (0.05, 0.28), (0.15, 0.26), (3.9, 0.26), (4.03, 0.28), (4.08, 0.38)],
        kemer=[(0, 0.68), (0.5, 0.9), (1.1, 0.97), (2.55, 0.97), (3.0, 0.92), (3.3, 0.92), (3.7, 0.86), (4.08, 0.62)],
        gen=[(0, 0.62), (0.1, 0.78), (0.6, 0.85), (2.0, 0.88), (3.4, 0.85), (3.9, 0.75), (4.08, 0.6)],
        tavan=[(0, 0.6), (0.5, 0.7), (1.2, 0.74), (2.2, 0.74), (2.6, 0.8), (4.08, 0.6)],
        teker_gen=0.17, omuz_r=0.08, tavan_r=0.18, sis=0.03, egim=0.02, alt_r=0.1, camurluk=True, kabarik=0.13, kabarik_gen=1.25,
        yan_cam=(1.05, 2.5), b_direk=[1.62], on_cam=(2.15, 2.6), arka_cam=(0.55, 0.95),
        kapi_cizgi=[1.55, 2.55], kol_u=[1.8], ayna_u=2.5, kemer_y=0.95,
        kaput=(2.75, 4.0), bagaj=(0.1, 0.8), jant="celik", jant_oran=0.55, mars_gen=0.13, mars_kalkik=0.03, egzoz=[-1, 1],
        on_yuz=[
            dict(x=0.56, z=0.8, e=(0.22, 0.22), m="krom", bicim=2.0, kal=0.008, nu=8, nv=8),
            dict(x=0.56, z=0.8, e=(0.18, 0.18), m="far", bicim=2.0, kal=0.013, kab=0.012, nu=8, nv=8),
            dict(x=0.17, z=0.56, e=(0.1, 0.05), m="izgara", k="krom", bicim=2.4, kal=0.006, nu=6, nv=2),
            dict(tur="kutu", x=0.0, y_ek=0.06, z=0.42, b=(1.42, 0.06, 0.07), m="krom", r=0.03),
            dict(tur="kutu", x=0.4, y_ek=0.02, z=0.42, b=(0.06, 0.12, 0.05), m="krom", r=0.015, cift=True),
            dict(x=0.0, z=0.86, e=(0.05, 0.05), m="krom", bicim=2.0, kal=0.014, cift=False, nu=6, nv=6, lod0=True),
        ] + plaka(0.55, kal=0.01),
        arka_yuz=[
            dict(x=0.6, z=0.74, e=(0.1, 0.17), m="stop", k="krom", bicim=2.4, kal=0.012, yan=0.4, nu=6, nv=6),
            dict(x=0.0, z=0.8, e=(0.32, 0.1), m="izgara", k="boya", bicim=6.0, kal=0.004, cift=False, nu=8, nv=4),
            dict(tur="cubuk", z=[0.77, 0.8, 0.83], x0=-0.14, x1=0.14, kal=0.008, m="boya", kalkik=0.006, lod0=True),
            dict(tur="kutu", x=0.0, y_ek=0.06, z=0.42, b=(1.42, 0.06, 0.07), m="krom", r=0.03),
            dict(tur="kutu", x=0.4, y_ek=0.02, z=0.42, b=(0.06, 0.12, 0.05), m="krom", r=0.015, cift=True),
        ] + plaka_arka(0.6),
    )


# ------------------------------------------------------------------ Toros (70-90'lar station wagon)
def toros():
    L, W = 4.42, 1.64
    return model(
        L, W, 1.45, 0.3, 0.95, 1.03,
        ust=[(0, 1.15), (0.02, 1.33), (0.08, 1.43), (0.18, 1.45), (2.55, 1.45), (2.7, 1.42), (3.2, 1.0), (3.3, 0.97), (4.1, 0.9),
             (4.35, 0.85), (4.42, 0.78)],
        alt=[(0, 0.36), (0.02, 0.28), (0.1, 0.24), (4.3, 0.24), (4.4, 0.28), (4.42, 0.36)],
        kemer=[(0, 0.95), (3.2, 0.93), (4.42, 0.9)],
        gen=[(0, 0.95), (0.02, 0.99), (0.08, 1.0), (4.32, 1.0), (4.4, 0.98), (4.42, 0.95)],
        tavan=[(0, 0.9), (2.6, 0.88), (3.2, 0.94), (4.42, 0.95)],
        teker_gen=0.17, omuz_r=0.02, tavan_r=0.045, sis=0.005, egim=0.01, alt_r=0.04,
        yan_cam=(0.16, 3.17), b_direk=[2.05, 1.05], on_cam=(2.7, 3.2), arka_cam=(0.0, 0.01),
        kapi_cizgi=[1.12, 2.08, 3.15], kol_u=[1.6, 2.65], ayna_u=3.1, kemer_y=0.92,
        kaput=(3.25, 4.33), jant="celik", jant_oran=0.6, kol_malz="krom", mars_malz="krom", mars_gen=0.025,
        on_yuz=[
            dict(x=0.53, z=0.74, e=(0.36, 0.16), m="far", k="krom", bicim=10.0, kal=0.009, nu=6, nv=4),
            dict(tur="dikey_cubuk", x=[sx * a for sx in (-1, 1) for a in (0.41, 0.47, 0.53, 0.59, 0.65)], z0=0.68, z1=0.8, kal=0.004,
                 m="far_ic", kalkik=0.011, lod0=True),
            dict(x=0.0, z=0.74, e=(0.6, 0.14), m="izgara", k="krom", bicim=10.0, kal=0.007, cift=False, nu=8, nv=4),
            dict(tur="cubuk", z=[0.71, 0.74, 0.77], x0=-0.28, x1=0.28, kal=0.008, m="krom_koyu", kalkik=0.01, lod0=True),
            dict(tur="tampon", z=0.46, h=0.08, m="krom", kalkik=0.05, sar=0.25),
            dict(tur="cubuk", z=[0.46], x0=-0.7, x1=0.7, kal=0.018, m="siyah", kalkik=0.053, lod0=True),
            dict(x=0.6, z=0.6, e=(0.12, 0.06), m="sinyal", k="krom", bicim=6.0, kal=0.008, nu=4, nv=2),
        ] + plaka(0.36, kal=0.01),
        arka_yuz=[
            dict(x=0.71, z=0.86, e=(0.15, 0.3), m="stop", k="krom", bicim=8.0, kal=0.008, yan=0.2),
            dict(x=0.71, z=0.76, e=(0.12, 0.07), m="sinyal", bicim=8.0, kal=0.0098, yan=0.2, nu=4, nv=2, lod0=True),
            dict(x=0.0, z=1.18, e=(1.22, 0.4), m="siyah_parlak", k="siyah", bicim=8.0, kal=0.006, cift=False, nu=8, nv=6),
            dict(tur="tampon", z=0.44, h=0.08, m="krom", kalkik=0.05, sar=0.25),
            dict(x=0.0, z=0.88, e=(0.08, 0.03), m="krom", bicim=4.0, kal=0.012, cift=False, nu=4, nv=2, lod0=True),
        ] + plaka_arka(0.7),
    )


# ------------------------------------------------------------------ Anadal (70'lerin yerli sedanı, dört yuvarlak far)
def anadal():
    L, W = 4.25, 1.62
    return model(
        L, W, 1.37, 0.29, 0.8, 0.95,
        ust=[(0, 0.9), (0.02, 0.96), (0.06, 0.98), (0.95, 0.99), (1.05, 1.03), (1.45, 1.34), (1.6, 1.37), (2.55, 1.37), (2.7, 1.34),
             (3.25, 0.99), (3.35, 0.97), (4.1, 0.93), (4.22, 0.9), (4.25, 0.84)],
        alt=[(0, 0.36), (0.02, 0.28), (0.1, 0.24), (4.12, 0.24), (4.23, 0.28), (4.25, 0.36)],
        kemer=[(0, 0.93), (4.25, 0.91)],
        gen=[(0, 0.93), (0.03, 0.98), (0.12, 1.0), (4.1, 1.0), (4.21, 0.98), (4.25, 0.94)],
        tavan=[(0, 0.93), (0.95, 0.92), (1.45, 0.84), (2.6, 0.84), (3.25, 0.92), (4.25, 0.93)],
        teker_gen=0.17, omuz_r=0.03, tavan_r=0.06, sis=0.01, egim=0.015, alt_r=0.05,
        yan_cam=(1.08, 3.22), b_direk=[2.15], on_cam=(2.7, 3.25), arka_cam=(1.0, 1.45),
        kapi_cizgi=[1.2, 2.15, 3.2], kol_u=[1.65, 2.75], ayna_u=3.15, kemer_y=0.9,
        kaput=(3.3, 4.18), bagaj=(0.1, 0.95), jant="celik", jant_oran=0.58, kol_malz="krom", mars_malz="krom", mars_gen=0.02,
        on_yuz=[
            dict(x=0.0, z=0.75, e=(1.3, 0.17), m="izgara", k="krom", bicim=12.0, kal=0.007, cift=False, nu=12, nv=4),
            dict(tur="cubuk", z=[0.72, 0.78], x0=-0.36, x1=0.36, kal=0.006, m="krom", kalkik=0.01, lod0=True),
            dict(x=0.47, z=0.75, e=(0.15, 0.15), m="krom", bicim=2.0, kal=0.01, nu=8, nv=8),
            dict(x=0.47, z=0.75, e=(0.12, 0.12), m="far", bicim=2.0, kal=0.014, kab=0.01, nu=8, nv=8),
            dict(x=0.65, z=0.75, e=(0.15, 0.15), m="krom", bicim=2.0, kal=0.01, nu=8, nv=8),
            dict(x=0.65, z=0.75, e=(0.12, 0.12), m="far", bicim=2.0, kal=0.014, kab=0.01, nu=8, nv=8),
            dict(tur="tampon", z=0.5, h=0.07, m="krom", kalkik=0.05, sar=0.3),
            dict(x=0.6, z=0.58, e=(0.1, 0.05), m="sinyal", k="krom", bicim=6.0, kal=0.008, nu=4, nv=2),
        ] + plaka(0.38, kal=0.01),
        arka_yuz=[
            dict(x=0.56, z=0.8, e=(0.34, 0.12), m="stop", k="krom", bicim=8.0, kal=0.008, yan=0.15),
            dict(x=0.68, z=0.8, e=(0.08, 0.1), m="sinyal", bicim=8.0, kal=0.0098, yan=0.15, nu=4, nv=2, lod0=True),
            dict(tur="tampon", z=0.48, h=0.07, m="krom", kalkik=0.05, sar=0.3),
        ] + plaka_arka(0.8),
    )


MODELLER = {"sahan": sahan, "dobla": dobla, "klio": klio, "korolla": korolla, "gulf": gulf, "pasat": pasat, "bavyera": bavyera,
            "mersedez": mersedez, "oudi": oudi, "suv": suv, "rober": rober, "porshe": porshe, "vosvos": vosvos, "toros": toros,
            "anadal": anadal}

if __name__ == "__main__":
    adlar = sys.argv[1:] or list(MODELLER)
    for a in adlar:
        B.araba_kur(a, MODELLER[a]())

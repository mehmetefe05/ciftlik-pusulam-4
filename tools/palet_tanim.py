"""Ortak renk paleti: araç parçaları ve kasaba binaları tek doku (tek malzeme) kullanır.

Her renk 16x16 piksellik bir hücredir. Modeller UV'lerini hücrenin ortasına koyar.
ORM dokusu: R = ortam (1), G = pürüzlülük, B = metallik.
"""

HUCRE = 16
SUTUN = 16

# ad: (renk hex, pürüzlülük, metallik)
RENKLER = [
    # --- araç parçaları ---
    ("cam", "1d2933", 0.05, 0.6),
    ("krom", "d9dde2", 0.12, 1.0),
    ("lastik", "1b1b1d", 0.92, 0.0),
    ("lastik_yan", "2a2a2d", 0.85, 0.0),
    ("jant", "b9bec4", 0.28, 0.9),
    ("jant_koyu", "2e3136", 0.5, 0.6),
    ("siyah", "16171a", 0.62, 0.0),
    ("siyah_parlak", "0c0d0f", 0.2, 0.2),
    ("far", "eef3f7", 0.08, 0.4),
    ("far_ic", "9aa6b1", 0.15, 0.9),
    ("stop", "b0151a", 0.15, 0.1),
    ("stop_koyu", "5c0a0d", 0.2, 0.1),
    ("sinyal", "e88a1a", 0.2, 0.1),
    ("plaka", "f1f1ec", 0.5, 0.0),
    ("plaka_mavi", "1f4fa8", 0.5, 0.0),
    ("ic", "26282c", 0.8, 0.0),
    ("izgara", "202226", 0.45, 0.5),
    ("kasa_ic", "3a3b3d", 0.75, 0.2),
    ("amblem", "c8a24a", 0.2, 1.0),
    ("pas", "7a4a2a", 0.9, 0.2),
    # --- zemin ve yol ---
    ("cizgi_beyaz", "e8e6df", 0.7, 0.0),
    ("cizgi_sari", "e7b53a", 0.7, 0.0),
    ("kaldirim", "a9a59c", 0.85, 0.0),
    ("kaldirim_tas", "8d8a83", 0.85, 0.0),
    ("bordur", "c9c5ba", 0.8, 0.0),
    ("toprak", "9b7b55", 0.95, 0.0),
    ("toprak_koyu", "7c603f", 0.95, 0.0),
    ("cakil", "b3a68f", 0.95, 0.0),
    ("cim", "6f9a45", 0.95, 0.0),
    ("cim_koyu", "557d37", 0.95, 0.0),
    ("yaprak", "5b8a3a", 0.9, 0.0),
    ("yaprak_koyu", "436e2d", 0.9, 0.0),
    ("yaprak_acik", "7aa84a", 0.9, 0.0),
    ("selvi", "3c5f2e", 0.9, 0.0),
    ("govde", "6b4b33", 0.9, 0.0),
    ("tas", "b8b1a3", 0.85, 0.0),
    ("tas_koyu", "8e8678", 0.85, 0.0),
    ("su", "4f8fb0", 0.05, 0.3),
    # --- binalar ---
    ("duvar_krem", "eadcbc", 0.85, 0.0),
    ("duvar_beyaz", "f1ede4", 0.85, 0.0),
    ("duvar_seftali", "e9b892", 0.85, 0.0),
    ("duvar_kiremit", "c9765a", 0.85, 0.0),
    ("duvar_sari", "e8cb7d", 0.85, 0.0),
    ("duvar_mavi", "a9c3cf", 0.85, 0.0),
    ("duvar_yesil", "b9cba3", 0.85, 0.0),
    ("duvar_gri", "bdbab3", 0.85, 0.0),
    ("duvar_tugla", "9c4f3a", 0.9, 0.0),
    ("cati_kiremit", "b4492f", 0.8, 0.0),
    ("cati_koyu", "7f3324", 0.8, 0.0),
    ("cati_gri", "5d6066", 0.7, 0.1),
    ("cati_duz", "9a958c", 0.9, 0.0),
    ("pencere", "39566a", 0.1, 0.5),
    ("pencere_acik", "6f93a8", 0.1, 0.5),
    ("cerceve", "f4f2ec", 0.6, 0.0),
    ("cerceve_koyu", "4a3a2c", 0.6, 0.0),
    ("ahsap", "8a5a36", 0.8, 0.0),
    ("ahsap_acik", "b98a5a", 0.8, 0.0),
    ("ahsap_koyu", "5b3a22", 0.8, 0.0),
    ("metal", "8f969d", 0.35, 0.8),
    ("metal_koyu", "4a4f55", 0.4, 0.7),
    ("konteyner", "d8d3c6", 0.6, 0.3),
    ("konteyner_mavi", "3c6f9e", 0.55, 0.3),
    ("tente_kirmizi", "c23a2e", 0.8, 0.0),
    ("tente_beyaz", "efeae0", 0.8, 0.0),
    ("tente_yesil", "2e8a57", 0.8, 0.0),
    ("tente_mavi", "2f64a8", 0.8, 0.0),
    ("tente_sari", "e5b02c", 0.8, 0.0),
    ("benzin_kirmizi", "d2332a", 0.5, 0.1),
    ("benzin_beyaz", "f4f4f2", 0.5, 0.1),
    ("tabela_sari", "f2c230", 0.5, 0.0),
    ("tabela_lacivert", "1f3a66", 0.5, 0.0),
    ("tabela_yesil", "2f7d4e", 0.5, 0.0),
    ("lamba", "fff3cf", 0.3, 0.0),
    ("cay_kirmizi", "a8261f", 0.4, 0.0),
    ("bank", "6d4a2e", 0.8, 0.0),
    ("cit_beyaz", "efece4", 0.8, 0.0),
    ("cit_yesil", "3c6e45", 0.7, 0.2),
    ("havuz", "6fb8d6", 0.05, 0.2),
    ("lastik_yigin", "242426", 0.9, 0.0),
    ("turuncu", "e9792b", 0.6, 0.0),
    ("ip_kirmizi", "d43a2e", 0.7, 0.0),
    ("bayrak_mavi", "2c63c7", 0.7, 0.0),
    ("bayrak_sari", "f2c94c", 0.7, 0.0),
    ("bayrak_yesil", "34a853", 0.7, 0.0),
    ("bayrak_kirmizi", "e5483b", 0.7, 0.0),
    ("far_cam", "2a333d", 0.04, 0.85),
    ("krom_koyu", "7a8088", 0.18, 1.0),
    ("far_lens", "c3ccd5", 0.05, 0.75),
]

SIRA = {ad: i for i, (ad, *_rest) in enumerate(RENKLER)}


def uv(ad: str) -> tuple[float, float]:
    """Hücrenin ortası, glTF UV (v aşağı) olarak değil Blender UV (v yukarı) olarak."""
    i = SIRA[ad]
    boyut = HUCRE * SUTUN
    sx, sy = i % SUTUN, i // SUTUN
    u = (sx * HUCRE + HUCRE / 2) / boyut
    v = 1.0 - (sy * HUCRE + HUCRE / 2) / boyut
    return (u, v)

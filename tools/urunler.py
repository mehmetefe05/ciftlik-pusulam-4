"""Ürün tanımları: ambalaj, boyut (m), renkler. Markaların hepsi uydurmadır."""
# tip: kutu / poset / loft ; b = (genişlik, yükseklik, derinlik)
U = {
 "makarna": dict(tip="poset", b=(.22,.32,.09), c1="#d8232a", c2="#ffcf3a", marka="Başakçık", ad="MAKARNA", alt="Burgu · 500 g", res="bugday"),
 "pirinc":  dict(tip="poset", b=(.23,.31,.11), c1="#0d7a4f", c2="#f6f1dc", marka="Ovabaşı", ad="PİRİNÇ", alt="Baldo · 1 kg", res="pirinc"),
 "cay":     dict(tip="kutu",  b=(.18,.27,.10), c1="#a3121c", c2="#f2b233", marka="Tepedem", ad="ÇAY", alt="Siyah çay · 500 g", res="cay"),
 "seker":   dict(tip="kutu",  b=(.24,.18,.13), c1="#1c5fb8", c2="#9fd0f7", marka="Karbeyaz", ad="KÜP ŞEKER", alt="1 kg", res="seker"),
 "salca":   dict(tip="loft",  b=(.17,.21,.17), c1="#c81e1e", c2="#ffe08a", marka="Güneşli Bağ", ad="SALÇA", alt="Domates · 830 g", res="domates"),
 "biskuvi": dict(tip="kutu",  b=(.27,.15,.08), c1="#f0a21d", c2="#7a3b12", marka="Çıtır Pıtır", ad="BİSKÜVİ", alt="Petibör · 400 g", res="biskuvi"),
 "cips":    dict(tip="poset", b=(.25,.33,.12), c1="#ffbf12", c2="#d3261c", marka="Hışır", ad="CİPS", alt="Klasik tuzlu", res="cips"),
 "cikolata":dict(tip="kutu",  b=(.13,.25,.035),c1="#5a2413", c2="#f2c14e", marka="Kakaolu Köy", ad="ÇİKOLATA", alt="Fındıklı · 80 g", res="cikolata"),
 "cekirdek":dict(tip="poset", b=(.20,.29,.08), c1="#1d1d24", c2="#ffd21f", marka="Çıt Çıt", ad="ÇEKİRDEK", alt="Kavrulmuş · 180 g", res="aycicek"),
 "gofret":  dict(tip="kutu",  b=(.26,.12,.06), c1="#7b2fb0", c2="#ffd9f0", marka="Kat Kat", ad="GOFRET", alt="Çikolatalı", res="gofret"),
 "deterjan":dict(tip="loft",  b=(.24,.36,.15), c1="#1767d1", c2="#ff9d2e", marka="Pırıltı", ad="DETERJAN", alt="Çamaşır · 3 L", res="kopuk"),
 "sabun":   dict(tip="kutu",  b=(.20,.14,.10), c1="#6db64a", c2="#fffbe6", marka="Zeytin Dalı", ad="SABUN", alt="4'lü paket", res="yaprak"),
 "sut":     dict(tip="karton",b=(.15,.30,.15), c1="#1e88d8", c2="#ffffff", marka="Yeşil Mera", ad="SÜT", alt="Günlük · 1 L", res="inek"),
 "ayran":   dict(tip="loft",  b=(.13,.18,.13), c1="#f7f9fb", c2="#1473c4", marka="Yayık", ad="AYRAN", alt="300 ml", res="damla"),
 "gazoz":   dict(tip="loft",  b=(.11,.31,.11), c1="#2f9e56", c2="#ffe14a", marka="Fıs", ad="GAZOZ", alt="Sade", res="kopuk"),
 "su":      dict(tip="loft",  b=(.23,.38,.23), c1="#9fd4f2", c2="#0c5aa6", marka="Dağpınar", ad="SU", alt="5 L", res="dag"),
 "yogurt":  dict(tip="loft",  b=(.24,.17,.24), c1="#ffffff", c2="#2a7fd0", marka="Yeşil Mera", ad="YOĞURT", alt="Tam yağlı · 1 kg", res="kase"),
 "yumurta": dict(tip="yumurta",b=(.34,.15,.17),c1="#b9a58b", c2="#e8c39a", marka="Köy Kümesi", ad="YUMURTA", alt="10'lu", res="yumurta"),
 "ekmek":   dict(tip="ekmek", b=(.36,.13,.16)),
 "simit":   dict(tip="simit", b=(.24,.05,.24)),
}

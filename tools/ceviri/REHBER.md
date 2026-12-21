# Mahalle Bakkalı — localization bible

The game: a cozy 3D shop sim. The player (a young man) reopens his grandfather's tiny neighborhood grocery,
fights a cheap chain store that opens across the street, and after 30 days buys that chain store and runs a
supermarket, later a whole chain. Warm, funny, small-community tone. The owner wants **natural, character-true
lines, not machine translation**. This is *transcreation*: every country gets its own version of the
neighborhood — names, places, holidays, food, institutions, sports — as if the game had been written there.

## Output format
For each language write `tools/ceviri/<code>.txt`: one line per source id, `id|text`, in id order, all ids.
- Write escapes exactly as in `liste.txt` (JSON style): newline = `\n`, quote = `\"`. Never put a real line break inside a line.
- Keep every format token and its order: `%s %d %02d %.3f %%`. Godot uses printf: a literal percent sign is `%%`.
  Turkish writes percent before the number (`%%%d` = "%15"); in your language write it the normal way (`%d%%` = "15%").
- Keep leading/trailing spaces and `\n` at the same places (strings are glued together in code: " · ", " ve ", "Görev: ").
- Money written into Turkish text ("600 TL", "0,25 TL", "1.500 TL") must become `{tl:N}` where N is the amount in kuruş
  (600 TL -> `{tl:60000}`, 0,25 TL -> `{tl:25}`, 1.500 TL -> `{tl:150000}`, 6.000 TL -> `{tl:600000}`, 200 TL -> `{tl:20000}`,
  1.000 TL -> `{tl:100000}`, 300 TL -> `{tl:30000}`). The game prints it in the local currency. `%s` amounts are already formatted.
- UI labels (buttons, tabs, short labels) must stay about as short as the Turkish (max ~1.3x). Story pages and dialog can breathe.
- Product names (ids 1103-1195) are inserted into sentences like "Keşke %s de olsa." The game lowercases them mid-sentence
  (except German, where nouns keep their capital). So write product names as bare nouns (no article), and write the
  `%s` dialog lines so they work with any product, singular or plural (German: avoid kein/keine agreement, e.g. "Was, %s alle?";
  Spanish/Portuguese: avoid gender agreement, e.g. "¿No hay %s?").
- Plural: the game does not pluralize. Prefer forms that read fine for any number ("Empty slots: %d", "%d customers").
- Lines mixing English into Turkish (the tourist) must be rewritten: the tourist mixes broken *local language* with his own
  language (see cast). Keep him sweet and funny.
- Player = the grandson; old people call him "son/kid" in the local way. Kids address the shopkeeper in the local way.
- Religious/cultural references move to the local equivalent (mosque/prayer -> church/mass in EN/ES/PT/DE; Indonesia keeps mosque).
- Do not invent new mechanics; keep the meaning a player needs (numbers, what an upgrade does, what to tap).
- Titles of hikaye pages and scenario names are short headings.

## Language versions
| code | country | shop is a… | currency | address of kids to shopkeeper | old person to player | young guy to player |
|---|---|---|---|---|---|---|
| en | USA (small town) | corner store | US$ | "Mister" | "son", "kiddo" | "bro", "man" |
| es | Mexico (a colonia) | tiendita / tienda de la esquina | MX$ (pesos) | "Don"/"señor" (kids: "señor") | "mijo" | "carnal", "güey" (light) |
| pt | Brazil (a bairro) | mercadinho | R$ | "tio" | "meu filho" | "mano" |
| de | Germany (a Viertel in a mid-size city) | Tante-Emma-Laden | € | first name / "du" (kids) | "mein Junge" | "Alter", "Bro" |
| id | Indonesia (a kampung in a city) | toko kelontong / warung | Rp | "Om"/"Pak" | "Nak" | "Bang" |

## Cast (Turkish key -> en / es / pt / de / id)
| Turkish | role | en | es | pt | de | id |
|---|---|---|---|---|---|---|
| Halil Dede (Halil, Halil Abi, Halil Usta) | grandfather, opened shop 1974 | Grandpa Harold (Harold) | el abuelo Hilario (don Hilario) | vô Horácio (seu Horácio) | Opa Heinrich (Heinrich) | Kakek Harun (Pak Harun) |
| Halil Market / Halil Zinciri / Halil Holding / Halil markası | supermarket, chain, holding, store brand | Harold's Market / Harold's chain / Harold Holdings / Harold's brand | Súper Hilario / Cadena Hilario / Grupo Hilario / marca Hilario | Mercado Horácio / Rede Horácio / Grupo Horácio / marca Horácio | Heinrichs Markt / Heinrichs Kette / Heinrich Holding / Heinrichs Eigenmarke | Harun Mart / Jaringan Harun / Harun Grup / merek Harun |
| Halil Bakkal (old sign) | | Harold's Grocery | Abarrotes Hilario | Mercearia Horácio | Kolonialwaren Heinrich | Toko Harun |
| Mahalle Bakkalı (game title, shop sign) | | The Corner Store | La Tiendita de la Esquina | Mercadinho do Bairro | Tante-Emma-Laden | Toko Kelontong Kampung |
| Ucuz Zincir | rival chain | CheapChain | SúperAhorro | Baratão | SparKette | MurahMart |
| MegaMart | big rival in tycoon part | MegaMart | MegaMart | MegaMart | MegaMart | MegaMart |
| Kerem Bey (Kerem) | chain manager, later friend | Mr. Kyle (Kyle) | el licenciado Rodrigo (Rodrigo) | seu Ricardo (Ricardo), the gerente | Herr Krüger (Krüger) | Pak Kevin (Kevin) |
| Fatma Teyze | old neighbor lady, granddaughter's wedding | Mrs. Margaret | doña Lupe | dona Fátima | Frau Hilde | Bu Siti |
| her granddaughter Elif (wedding) | | Emily | Andrea | Larissa | Jule | Indah |
| Muhtar Rıza Bey | elected neighborhood head, election arc | Councilman Ray | don Ramiro, el jefe de la colonia | seu Reinaldo, presidente da associação de moradores | Ortsvorsteher Reinhard | Pak RT Rizal (Ketua RT) |
| Gece Bekçisi Hamdi (Bekçi Hamdi) | night watchman retiring | Night Watchman Walt | don Chema, el velador | seu Zé, o vigia | Nachtwächter Helmut | Pak Hamdi, satpam malam |
| Mert | broke university student | Matt | Mateo | Mateus | Max | Rizky |
| Can / Ege / Yiğit | boys ~9 | Jake / Ethan / Liam | Diego / Santi / Emiliano | Pedro / Davi / Arthur | Lukas / Finn / Paul | Budi / Dimas / Arif |
| Defne / Zehra / Nil | girls ~8 | Lily / Emma / Zoe | Sofi / Valeria / Ximena | Alice / Helena / Laura | Mia / Lena / Emma | Putri / Nabila / Salsa |
| Ayşe / Melike / Buse | young woman, pharmacy assistant arc | Amy / Megan / Brooke | Ana / Mariana / Fer | Ana / Mariana / Bruna | Anna / Melanie / Lisa | Ayu / Mega / Dewi |
| Hasan Usta (Hasan) | house painter, loses job, debt arc | Tony the painter (Tony) | el maestro Chuy (Chuy) | seu Toninho, o pintor (Toninho) | Malermeister Horst (Horst) | Pak Hasan, tukang cat (Hasan) |
| Zeynep Hanım / Sevda Hanım | primary-school teacher | Ms. Johnson / Ms. Carter | la maestra Lucía / la maestra Rosa | professora Sônia / professora Regina | Frau Lehmann / Frau Schulz | Bu Ani / Bu Rina |
| Kemal / Serkan / Tolga | taxi driver, baby arc | Mike / Steve / Tom | Toño / Beto / Paco | Marcão / Serginho / Tiago | Kai / Sven / Tobias | Pak Joko / Pak Agus / Pak Teguh |
| baby Halime (named after grandma) | | Rose | Carmen | Rosa | Frieda | Aisyah |
| Hatice Nine / Emine Nine | old granny, sweet on grandpa | Grandma Edna / Grandma Ruth | doña Cata / doña Chela | vó Cida / vó Lurdes | Oma Erna / Oma Liesel | Nek Ijah / Nek Romlah |
| İsmail Dede | grandpa's old army friend | Old Ike | don Ismael | seu Ismael | Opa Ernst | Kakek Ismail |
| Selin / Ceren / İrem | university student girl, thesis arc | Chloe / Sarah / Rachel | Camila / Renata / Isa | Júlia / Beatriz / Isabela | Sophie / Clara / Jana | Nadia / Citra / Intan |
| Derya Hanım / Avukat Pınar | busy lawyer | Ms. Diane / Attorney Pam | la licenciada Daniela / la licenciada Paty | doutora Débora / doutora Paula | Frau Dr. Berger / Anwältin Petra | Bu Diana / Pengacara Rani |
| Burak / Emre / Onur | sporty guy, amateur football arc | Brad / Tyler / Josh | Bruno / Emilio / Rafa | Bruno / Rafael / Léo | Ben / Jonas / Tim | Bayu / Eko / Andi |
| Cemal Amca / Orhan Amca | retiree, lost wallet, board-game champion | Old Charlie / Mr. Owen | don Carlos / don Octavio | seu Carlos / seu Valdir | Onkel Karl / Onkel Willi | Pak Darto / Pak Oman |
| Kasap Osman (Osman Abi) | butcher next door, later runs the old shop | Oscar the Butcher (Oscar) | don Memo, el carnicero (don Memo) | seu Orlando, o açougueiro (seu Orlando) | Metzger Otto (Otto) | Pak Usman, tukang daging (Pak Usman) |
| Turist John / Turist Hans | foreign tourist, learning the language (Hans has the arc) | Tourist Pierre / Tourist Hans (German, mixes German words: "Danke", "sehr gut", "ja") | Turista John / Turista Hans (Hans: German, mixes English+German into broken Spanish) | Turista John / Turista Hans (same idea, broken Portuguese) | Tourist John / Tourist Jack (Jack is American and has the arc; broken German with English words) | Turis John / Turis Hans (Hans: German, broken Indonesian + English) |
| Pamuk (the cat) | | Snowball | Copito | Floquinho | Flocke | Kapas |
| staff: Kasiyer Elif, Sinan, Zehra, Murat, Esra, Okan | cashiers | Ellie, Sam, Zara, Mark, Erin, Owen | Elena, Sergio, Xóchitl, Mauricio, Estela, Omar | Elisa, Sílvio, Zélia, Marcos, Érica, Otávio | Ella, Simon, Sina, Moritz, Eva, Oskar | Elisa, Sandi, Zahra, Made, Eka, Oki |
| Çırak Yusuf, Emre, Kaan, Deniz | stock boys | Joey, Eddie, Corey, Danny | Pepe, Chava, Quique, Dani | Juninho, Edu, Caio, Diego | Yannick, Emil, Kilian, Dennis | Yusuf, Edo, Kadek, Deni |
| Nuri Abi | older employee who places orders | Uncle Ned (Ned) | don Nacho | seu Nelson | Norbert | Pak Nur |
| branch managers Selim, Gülay, Barış, Nermin, Tarık, Sevgi, Ozan, Hülya, Cengiz, Aslı, Erkan, Filiz | | Sean, Gloria, Barry, Nancy, Travis, Sandra, Owen→use Oliver, Holly, Craig, Ashley, Eric, Fiona | Saúl, Gloria, Bernardo, Norma, Toño→use Tadeo, Silvia, Óscar, Hilda, César, Alma, Ernesto, Fabiola | Sérgio, Glória, Baltazar, Neide, Tarcísio, Simone, Otávio→use Osmar, Hilda, Celso, Aline, Everton, Fabiana | Sebastian, Gabi, Bernd, Nicole, Thomas, Sabine, Oliver, Heike, Carsten, Anja, Erik, Franzi | Slamet, Gita, Bambang, Nur, Taufik, Sari, Okta, Heni, Cahyo, Astri, Erwin, Fitri |

## Places, institutions, culture
| Turkish | en | es | pt | de | id |
|---|---|---|---|---|---|
| mahalle (neighborhood) | neighborhood / block | colonia / barrio | bairro | Viertel / Kiez | kampung / lingkungan |
| Neighborhoods: Bizim Mahalle, Yeşilova, Eski Çarşı, Irmak Kenarı, Üniversite, Sanayi, Şehir Merkezi | Our Neighborhood, Greenvale, Old Market, Riverside, University, Industrial Park, Downtown | Nuestra Colonia, Valle Verde, Mercado Viejo, Ribera del Río, Universidad, Zona Industrial, Centro | Nosso Bairro, Vale Verde, Mercado Velho, Beira-Rio, Universidade, Distrito Industrial, Centro | Unser Viertel, Grünau, Altmarkt, Flussufer, Uni-Viertel, Gewerbegebiet, Innenstadt | Kampung Kita, Lembah Hijau, Pasar Lama, Tepi Sungai, Kampus, Kawasan Industri, Pusat Kota |
| Zabıta / Belediye zabıtası (inspection of shelves & price tags, fines) | city inspector (Code Enforcement) | inspector del municipio | fiscal da prefeitura | das Ordnungsamt | Satpol PP |
| Belediye | the city | el municipio | a prefeitura | die Stadt | pemda / kelurahan |
| Muhtar / muhtarlık / muhtarlık seçimi | councilman / council office / council election | jefe de colonia / la jefatura / elección de jefe de colonia | presidente da associação / associação / eleição da associação | Ortsvorsteher / Ortsamt / Ortsbeiratswahl | Ketua RT / pos RT / pemilihan Ketua RT |
| derbi (big football match, seeds+chips+soda) | the big game (football on TV) | el Clásico | o clássico | das Derby | laga derbi (Persija vs Persib style) |
| Bayram (candy, chocolate, cologne sell; kids come with pocket money) | Christmas | Navidad | Natal | Weihnachten | Lebaran (Idul Fitri; THR money, kue) |
| kahve(hane) where old men talk | the diner | la plaza / la cantina | o boteco | die Stammkneipe | warung kopi |
| tavla | checkers | dominó | dominó | Skat | catur / gaple |
| halı saha | pickup soccer | fútbol rápido | pelada | Bolzplatz / Hobbykick | futsal |
| askerden döndü | is back from the Army | regresó del cuartel | voltou do quartel | ist vom Bund zurück | pulang dari pendidikan militer |
| cami / namaz | church / Mass | misa / iglesia | missa / igreja | Kirche / Gottesdienst | masjid / salat (keep) |
| veresiye defteri (shop tab book) | the tab / tab book | la libreta de fiado / fiado | caderninho do fiado / fiado | Anschreibebuch / anschreiben | buku utang / ngutang |
| toptancı | wholesaler | el mayorista | o atacadista | der Großhändler | grosir / agen |
| çırak | stock boy | chalán / ayudante | ajudante | Aushilfe | pegawai / anak buah |
| kepenk (roll-down shutter) | the shutter | la cortina (metálica) | a porta de aço | der Rollladen | rolling door |
| zam (price hike) | price hike | aumento de precios | aumento | Preiserhöhung | kenaikan harga |
| kar yağdı (snow keeps people local) | snow day | heladas / frío fuerte → use "tormenta" (heavy storm, nobody goes downtown) | temporal (big rainstorm) | Schneechaos | hujan deras / banjir (heavy rain, nobody goes to the mall) |
| emekli maaşı | Social Security check | la pensión | aposentadoria | die Rente | uang pensiun |
| lokum (sweets handed out) | fudge | dulces / cajeta | paçoca | Pralinen | dodol |
| simit + çay (night shift fuel) | coffee and a donut | café y pan dulce | café e pão de queijo | Kaffee und Brötchen | kopi dan gorengan |
| Mahalle Lirası (money design) | Neighborhood Dollar | Peso del Barrio | Real do Bairro | Kiez-Euro | Rupiah Kampung |

## Products (ids 1103-1195, shelf signs 1196-1214, 1483-1488)
Localize to what that store would sell, keeping the same kind of item so the 3D model still fits:
- Simit -> en "Bagel", es "Rosca de ajonjolí", pt "Rosca de gergelim", de "Sesamring", id "Roti wijen".
- Ayran -> en "Yogurt drink", es "Yogur para beber", pt "Iogurte de beber", de "Ayran", id "Yogurt minum".
- Türk kahvesi -> en "Ground coffee", es "Café de olla", pt "Café em pó", de "Filterkaffee", id "Kopi bubuk".
- Sucuk -> en "Smoked sausage", es "Chorizo", pt "Linguiça", de "Mettwurst", id "Sosis asap".
- Lokum -> en "Fudge", es "Cajeta", pt "Paçoca", de "Fruchtgummi", id "Dodol".
- Tahin helva -> en "Peanut brittle", es "Mazapán", pt "Pé de moleque", de "Marzipan", id "Enting-enting".
- Çekirdek -> en "Sunflower seeds", es "Pepitas", pt "Semente de girassol", de "Sonnenblumenkerne", id "Kuaci".
- Peynir / Kaşar -> two cheeses: en "Cheese" / "Cheddar", es "Queso fresco" / "Queso Oaxaca", pt "Queijo minas" / "Muçarela", de "Frischkäse" / "Gouda", id "Keju" / "Keju cheddar".
- Kolonya -> en "Cologne", es "Agua de colonia", pt "Colônia", de "Kölnisch Wasser", id "Minyak wangi".
- Labne -> en "Cream cheese", es "Queso crema", pt "Requeijão", de "Quark", id "Keju krim".
- Pul biber -> en "Chili flakes", es "Chile en polvo", pt "Pimenta calabresa", de "Chiliflocken", id "Bubuk cabai".
- Others: translate naturally (Makarna -> Pasta, Salça -> Tomato paste, Bulgur -> Bulgur/"Trigo" etc).

## Texture texts and labels
Also write:
1. `tools/ceviri/<code>_etiket.txt`: for every line `key|marka|AD|alt` of `etiket_tr.txt`, the same key with a local
   fictional brand (same brand -> same local brand everywhere; invent warm local-sounding brands, never real ones),
   the product name in CAPS as printed on the pack (short, it must fit; max ~12 letters if possible), and the small
   line (variety · size, local units: US may use oz/lb next to g? keep metric everywhere except en where you may write
   "16 oz", "1 lb", "1 gal" if natural).
2. `tools/ceviri/<code>_doku.txt`: for every line `key|text` of `doku_tr.txt`, same key, local text (`<br>` = line break,
   keep it; "MAHALLE BANK"-style names are fictional banks; street shops are barber, butcher, pharmacy, tailor, tea house ->
   use a local equivalent for the tea house: en "DINER", es "CAFÉ", pt "PADARIA", de "BÄCKEREI", id "WARKOP").
   `madeni_buyuk` / `madeni_kucuk` = the word printed on big and small coins (en: "DOLLAR" / "CENTS", es: "PESOS" / "CENTAVOS",
   pt: "REAL" / "CENTAVOS", de: "EURO" / "CENT", id: "RUPIAH" / "RUPIAH"). Opening hours on the bread poster in local style.

When done, run `python3 tools/ceviri_kontrol.py <code>` and fix every problem it reports.

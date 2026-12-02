# SON FENER

🏆 **GameUp Türkiye · Games for Climate Game Jam (HP Türkiye & UNDP ICPSD, 30 Ekim–1 Kasım 2026): 250 proje arasından ilk 10**

> *Karanlıkta tek bir ışık, onlarca hayat.*

**Odak alanları:** Okyanuslar ve Denizler · İklim Değişikliği Odağında Eğitim · Yenilenebilir Enerji ve Sürdürülebilirlik

Yıl 2026. İklim değişiyor: denizler ısınıyor, fırtınalar her yıl biraz daha sertleşiyor.
Sen sahildeki son deniz fenerisin. Gemiler karanlıkta kör ilerliyor ve ışığına yakalanan her gemi
limana döner. Petrol tankerleri de denizde. Kayaya çarpan bir tanker petrol sızdırır ve denizi
kirletir. Fenerin flaşı yanındaki rüzgâr türbininden şarj olur. 2026'dan 2050'ye kadar ne kadar
gemiyi ve denizi koruyabileceksin?

## Oyna

- **Tarayıcıda (kurulum gerekmez):** https://nazife-fdnl.github.io/son-fener-web/
- **Kaynak kod:** Godot 4.3+ → Import → `project.godot` → ▶

<p align="center">
  <img src="docs/baslik.jpg" width="49%" alt="Son Fener başlık ekranı" />
  <img src="docs/oynanis.jpg" width="49%" alt="Son Fener oynanış" />
</p>

## Kontroller

| Tuş | İşlev |
|---|---|
| Fare | Işık huzmesini çevir |
| Sol tık / Enter | Başla / tekrar oyna / bilgi kartını geç |
| Space / Sağ tık | Flaş: her yer bir anlığına aydınlanır |
| A / D, ← / → | Huzmeyi klavyeyle çevir |
| F | Tam ekran aç/kapat |
| M | Sesi aç/kapat |
| Esc | Oyunu bitir |

## Kurallar

- Gemiyi limandaki kesikli çembere ulaştırırsan puan alırsın. Arka arkaya kurtarışlar **kombo** yapar (en fazla x5).
- Kayaya çarpan, karaya oturan ya da kaybolan gemi **1 can** götürür. Oyuna 3 canla başlarsın.
- **Petrol tankeri** kayaya çarparsa denize **petrol sızar**. Leke yayılır, kalıcıdır ve içinden geçen gemileri yavaşlatır.
- **Deniz Sağlığı** göstergesi: Sızıntı başına −30, diğer kazalar −5. Sızıntısız geçen yıl +10. **Deniz ölürse oyun biter.**
- Kayalar yalnızca ışıkta görünür. Işık çekilince birkaç saniye hafızanda soluk bir çizgi olarak kalır.
- **Flaşı rüzgâr türbini şarj eder.** Rüzgâr ne kadar sertse flaş o kadar çabuk dolar.
- Hiç gemi kaybetmeden biten yıl **+1 can** kazandırır (en fazla 5).
- Her yılın sonunda doğrulanmış kaynaklardan bir **"Biliyor muydun?"** kartı gelir.

## Yıllar

| Yıl | Yenilik |
|---|---|
| 2026 | Balıkçı tekneleri, sakin deniz |
| 2030 | Sürat tekneleri ve **petrol tankerleri** |
| 2035 | Isınan deniz **sis** getirir, huzme kısalır |
| 2040 | **Fırtına + yük gemileri**, şimşekler |
| 2045+ | Fırtına sürer, sis gelip gider, gemi sayısı ve rüzgâr artar |

Puanlar: Balıkçı 100 · Sürat 150 · Yük 250 · Tanker 300 (× kombo). Her yıl sonunda 200 × yıl bonusu.

## Bilgi kartlarının kaynakları

| Bilgi | Kaynak |
|---|---|
| Exxon Valdez (1989) yaklaşık 41 milyon litre (11 milyon galon) petrol döktü | NOAA |
| 1880'den bu yana küresel deniz seviyesi 21–24 cm yükseldi | NOAA Climate.gov |
| Akdeniz dünya ortalamasından %20 daha hızlı ısınıyor | MedECC (2020) |
| En şiddetli (4–5. kategori) fırtınaların oranının artması bekleniyor | IPCC AR6 |
| Fazla ısının ~%90'ını okyanuslar emdi; 2024 en sıcak yıl | NASA |
| Okyanus CO₂'nin ~%30'unu emiyor ve asitleşiyor | NOAA |
| Türkiye 2025'te elektriğinin %22'sini rüzgâr ve güneşten üretti | Ember, Türkiye Elektrik Görünümü 2026 |

## Teknik

- Godot 4.3, GDScript, **GL Compatibility** renderer (web'e uygun).
- Hazır görsel kullanılmadı: bütün grafikler kodla çiziliyor. Karanlık ve ışık tek bir tam ekran shader ile yapılıyor (`shaders/darkness.gdshader`).
- Bütün sesler Python ile prosedürel olarak üretildi (`audio/`).
- Fontlar: Cinzel ve Nunito (SIL Open Font License).

```
scripts/main.gd      oyun yöneticisi: yıllar, spawn, çarpışma, puan, deniz sağlığı, sızıntılar
scripts/ship.gd      gemi türleri (balıkçı, sürat, yük, tanker), davranış ve çizim
scripts/rock.gd      kaya
scripts/overlay.gd   fener, rüzgâr türbini, liman, kıyı, petrol lekeleri, yağmur
scripts/glow.gd      huzmenin parlaması
scripts/hud.gd       arayüz, bilgi kartları, başlık ve oyun sonu ekranları
```

## Lisans

Kod MIT lisanslıdır, ayrıntılar için [LICENSE](LICENSE). Fontlar kendi lisanslarına (SIL Open Font License) tabidir.

# Silver Palace HUD

Bu klasör üç Aurora modunun güncel Lua kaynaklarını, arayüz çizim kodlarını, derleme araçlarını ve çevrimdışı testlerini içerir. Modlar ayrı ayrı çalışır. Kaynaklar ve testler için geçici çalışma klasörlerine ihtiyaç yoktur.

| Mod | Kısayol | İşlev |
| --- | --- | --- |
| Swap Ready 1.1.1 | Ctrl + Home | Geçişi engellenen karakterin portresini grileştirir. |
| Ult Ready 1.8.0 | Ctrl + End | Portrenin üzerinde şampanya tonunda bir yay, son iki saniyede saliseleri de gösteren sayaç, hazır olunca sabit bir elmas gösterir. |
| Skill Cooldowns 2.2.0 | Ctrl + Insert, menü: Ctrl + Delete | Her portrenin sağ kenarına o karakterin oyundaki kendi beceri çubuğunu (kılıç, yay, mermi yuvaları, gül...) küçültüp kıvırarak yerleştirir. Menüden tek tek karakterler gizlenebilir. |

Aç/kapat kısayolları oyun oturumu boyunca geçerlidir. Menüdeki seçimler kalıcıdır. Modları kalıcı olarak Aurora üzerinden açıp kapatabilirsin. Modların çalışması için teşhis modu gerekmez.

## Göstergeler

Göstergeler doğrudan Lua ile Unreal'ın UMG bileşenlerinden oluşturulur. Oyun paketlerinde yalnızca Lua modülleri bulunur. Beceri çubukları oyunun kendi dokularıdır: mod onları yolundan yükler, hiçbir resim dosyası taşımaz. Aurora mod listesindeki mevcut ikonlar ayrı tutulur.

- İki saniyeden fazla süre varken üstteki sayı bir sonraki tam saniyeye yuvarlanır. Son iki saniyede kalan süre `2.00`, `1.87`, `0.43` biçiminde görünür. Mod bu aralıkta her karede oyundan güncel süreyi alır. Görülebilen adımlar oyunun veri yenileme hızına ve kare hızına bağlıdır. Saat durursa sayı da durur. Süre bitmeden `0.00` görünmez. Sayaç 99 saniyenin üzerinde 99+ gösterir. Oyunun kendi PC göstergesi gibi, süre deposunun sıfır ve tam dolu değerlerini bekleme dışında kabul eder. Enerji tam doluysa ve bilinen bir bekleme yoksa yayın tepesinde tek bir elmas görünür. Ult Ready açıkken oyunun sarı ulti alevi gizlenir. Ctrl + End ile kapatıldığında eski opaklığına döner. Oyunun seçili karaktere verdiği arka ışık korunur. Daha önce aktif görülen bir sayaçtan veri kesilirse sayı gizlenir, süre bitmiş kabul edilmez.
- Sağ kenardaki çubuk, karakter sahadayken ekranın altında gördüğün çubuktur. Parçaların yeri ve boyu oyunun kendi arayüz ağacından alındı, sonra portrenin çevresine büküldü: oyundaki sol uç yukarıda, sağ uç aşağıdadır. Dolgu E çubuğunun gerçek doluluğudur.
- Sönük çerçeve E'nin henüz hazır olmadığını, parlak çerçeve kullanılabildiğini gösterir. Oyunda sönük ve parlak çerçeve dokusu olan karakterlerde bu iki doku, diğerlerinde aynı dokunun açık tonu kullanılır. Animasyon, hedef ve kombo koşulları kullanımı yine de etkileyebilir.
- Mermi, pil, yaprak, kanat gibi parçalar yalnızca oyunun çubuğunda da varsa çizilir. Parlak parça dolu, koyu parça boştur. Şişeler aşağıdan yukarı dolar. Çubuk can halkasına, ulti yayına ve numara kutusuna değmez.
- `~4s` yaklaşık dört saniye demektir. E sayacı, kullanım eşiği biliniyorsa ve kaynak en az beş örnekte, en az 0,55 saniye boyunca düzenli doluyorsa çubuğun alt ucunun solunda görünür. Çubuk bu sırada görünmeye devam eder.
- Kurallar oyunun kendi beceri çubuğu kodundan alındı (aşağıdaki tablo). Yedekteki karakterler de canlı okunur. Tek istisna Tinsley: oyun mermi yuvalarını yalnızca o sahadayken bildirir, yedekteyken son görülen yuvalar kalır. Hiç sahaya çıkmadıysa ve mermi deposu boşsa yuvalar boş çizilir, depo doluysa bir şey gösterilmez. Veri vermeyen, boş, yasaklı veya ölü yuvalarda gösterge gizlenir. Wanted Poster modunda (Hilbert oteli) göstergeler bilerek gizlidir.
- Her mod portre panelinin ekrandaki eğimini iki eksende ölçüp yalnızca kendi göstergelerini düzeltir. 1080p oyun içi kontrolde 100 yerel birim yaklaşık 60 ekran pikseline karşılık geldi. Üstteki ulti yayı 5,2 birim (yaklaşık 3,1 piksel) kalınlığındadır. Kalınlık dışa doğru artar ve can halkasıyla arasındaki boşluk sabit kalır. Ulti ve E sayaçlarında oyunun yazı tipi 20 ve 16 boyutlarında kullanılır. Ekran ölçeği ve oyunun kendi arayüz ayarları fiziksel piksel sayısını etkileyebilir.

## Karakter menüsü

Ctrl + Delete, Skill Cooldowns'un İngilizce menüsünü açar ve kapatır. X, menünün dışına tıklamak ve Esc de kapatır.

- Üst sırada aktif takım, altında oyundaki 20 karakter yuvarlak avatarlarıyla durur. Dedektif bir kez, oyuncunun kendi görünümüyle listelenir. Bensen'in bu sürümde avatarı olmadığı için listede yoktur.
- Avatara tıklamak o karakterin bütün göstergesini gizler, tekrar tıklamak geri getirir. Gizlenen karakter gri görünür.
- Kendi enerjisi olan ikinci bir göstergesi (mermi, çiçek, pil, şişe, ok...) olan 12 karakterin avatarında küçük bir daire vardır. Küçük daire yalnızca bu ikinci göstergeyi açıp kapatır. Karakter gizliyken küçük daire açılırsa yalnızca ikinci gösterge görünür.
- Seçimler oyunun Saved dizinindeki `SkillCooldowns/hidden.txt` dosyasında satır satır tutulur (`Munin`, `Munin.extra`). Dosya silinirse her şey yeniden görünür.

## Karakter çubukları

"Hazır" sütunu parlak çerçevenin koşuludur. Adlar oyunun iç adlarıdır.

| Karakter | Çubuğun biçimi | Dolgu | Hazır | Ek parçalar |
| --- | --- | --- | --- | --- |
| Munin (dedektif) | Ok uçlu lacivert çubuk | Güçlü mermi şarjı | En az 1 mermi veya şarj dolu | 6 mermi |
| Gratia | Kılıç | Enerji | Dolu | yok |
| SuSan | İnce çubuk ve üstünde yay | Enerji | Dolu veya basılı E dolu | 2 kanat (basılı E yarıları) + ok (şarjlı saldırı) |
| Tinsley | Mermi yuvaları ve silah | yok | Yuvaların kendisi gösterir | 3 yuva (üçlü atış üç mermi) + şarjlı mermi |
| Alf | Çiçekli, 6 bölmeli pembe çubuk | Pompalı, silah değişince alev makinesi | Dolu* | 6 çiçek, altısı dolunca uyanan yüz |
| Argos | Ejder kabzalı tüfek | Enerji | Dolu | Çiçek: en az bedel sağlandı |
| Ashley | Turuncu tüfek | Enerji, 2. silahta işaret fişeği | %25 üstü, 2. silahta dolu | 5 kademede yanan 9 kılıç |
| Bentham | Orak | İki yarım | Yarım | 6 puan |
| Cordelia | Motorlu testere | Üç kademe | Dolu* | 2 işaret + testere diski |
| Cynthia | Balık kuyruklu turuncu çubuk | Enerji | Dolu* | Şişe (dolar) |
| Faessy | Kanatlı ve çiçekli çubuk | Enerji | Çerçeve E ile değil, kalkan doldukça yanar | Yüz: çubuk yarıyı geçti |
| Firtho | Makas saplı bıçak | Enerji | Oyunun eşiği (%55) | yok |
| Grimm | Tabanca | İki yarım | Yarım | 3 pil |
| Gucia | İnce çubuk | Enerji | Dolu veya ZanShin etkin | ZanShin şişesi (dolar) |
| Lisa | Şarj cihazı | Enerji | Dolu | 3 şarjlı saldırı bölmesi |
| Lorin | Tüfek | Enerji | Dolu veya 2 küre | 2 küre |
| Morgane | Ejder iskeleti | Enerji | %60 | yok |
| Rex | Zincirli iki sopa | İki yarım, hazır olunca kırmızı | Yarım veya 3 yıldız | 3 yıldız (içi boş parlak yıldız: sıradaki kazanılabilir) |
| Rosy | Altı sap ve yaprak, diken süresince gül | Dikenlerin kalanı | 6 yaprak | 6 yaprak |
| Skink | Ejder başlı 6 bölme | Enerji | En az biraz enerji | yok |
| Bensen | Ortak düz çerçeve (kendi dokuları bu sürümde yok) | İki yarım | Yarım | yok |

\* Oyun bu karakterler için en az bedel tanımlamıyor. Çerçeve yalnızca çubuk tam doluyken parlar, E daha erken de kullanılabilir.

## Dosyalar

- `src/` altında düzenlenebilir Lua kaynakları var. Her modun kendi klasörü ve farklı giriş dosyası var. Derleyici metin dosyalarının paket içindeki uzantısını .luac olarak değiştirir.
- `inputs/` altında mevcut oyun sürümünün üç yerel Lua modülü bulunur. Oyunun kendi dosyaları oldukları için açık kaynak depoda yer almazlar, ayrıntı `inputs/README.md` içindedir. Bunlar orijinal davranışı çağırmak için gerekli ikili dosyalardır. Büyük oyun güncellemelerinden sonra uyumluluklarını kontrol et.
- `src/Shared/Portrait.lua` yerleşim, yazı tipi ve renk işlemlerini içerir. Her mod bu kodu kendi modül adıyla paketler. `UltReady_Gauge.lua` ve `SkillCooldowns_Gauge.lua` gösterge konumlarını ve çizimlerini belirler.
- `SkillCooldowns_State.lua` karakter kurallarını, `SkillCooldowns_Art.lua` her çubuğun parçalarını (doku, yer, boy, renk; ölçüler oyunun çubuk pikselleridir), `SkillCooldowns_Strip.lua` çizimi içerir. Parçalar düz bir sayfada birleştirilir, üçgen ağla portrenin çevresine bükülür, ekranın beş katı boyda boyanır ve yarıya bölünerek küçültülür. Oyun dokularında küçük boy (mip) bulunmadığı için bu adım tırtığı önler. Her resim bir kez boyanır; sonra yalnızca gösterilir, gizlenir veya kesilir. Bir doku bulunamazsa çubuğun yerine portrenin altında düz bir yay gelir ve günlüğe bir satır yazılır.
- `SkillCooldowns_Menu.lua` karakter menüsünü, `SkillCooldowns_Options.lua` gizleme seçimlerini ve dosyasını içerir. İkinci göstergesi olan karakterler `SkillCooldowns_Art.lua` sonundaki `Art.extra` tablosundadır.
- `tools/mkpak.py` ve `tools/unpak.py` yerel paketler için kullanılır. `tests/` altındaki testler Lua 5.4 ile paketlerden çıkan gerçek dosyaları sahte oyun ortamında çalıştırır.
- `dist/` ve `backups/` depoda yoktur. `dist/` altında Aurora klasörleri ve ayrı ZIP dosyaları oluşur. Ana çalışma klasöründeki `backups/` dizini önceki sürümleri saklar. Kaynak arşivinde derlenmiş modların yedekleri yoktur.

## Yeniden derleme ve test

Python 3 yeterli. Testler Lupa 2.9 (Lua 5.4) kullanır: `pip install lupa`. Yerel çalışma klasöründe Windows ve Python 3.13 x64 için `deps/` içinde hazır bir kopya vardır, depoda yoktur.

Proje kökünde tam derleme ve yedi mod kombinasyonunun testi

```powershell
python .\tools\build.py
```

Derleme araçları oyundaki dosyaları değiştirmez. Kurulum için oyun kapalıyken istediğin modun `dist` altındaki klasörünü AuroraMods'a kopyala. Aynı modun iki sürümünü birden etkinleştirme. Kurulu paketlerle derlemeyi karşılaştırmak için proje kökünde şu komutu çalıştırabilirsin.

```powershell
python .\tools\build.py --verify "<oyun klasörü>\SilverPalace\Content\Paks\AuroraMods"
```

## Oyun içi kontrol

Aurora'yı yeniden başlatıp modları etkinleştir. Savaşta ulti kullandıktan sonra başka karaktere geç. Üstteki sayı hem sahada hem yedekte azalmalı ve süre bitince kaybolmalı. Enerji önce dolarsa süre bitene kadar elmas görünmemeli. Mermi harcayınca çubuğun yanındaki mermiler tek tek sönmeli. E becerisi düzenli dolmayan bir karakterde saniye görmemen normaldir. Hata oluşursa oyunun Saved dizinindeki UltReady/log.txt ve SkillCooldowns/log.txt dosyalarına bakabilirsin.

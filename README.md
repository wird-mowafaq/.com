# وِرد د. موفّق رحمه الله

موقع قرآني يعمل كتطبيق ويب: https://wird-mowafaq.github.io/.com/

## الملفات
- `index.html` الموقع كله، و`sw.js` للعمل دون إنترنت (ارفع رقم الإصدار فيه عند كل تعديل).
- `wird-search.js` البحث في الآيات، `quran-downloader.html` صفحة التنزيل، `404.html`.
- `adhan*.mp3` أصوات الأذان. لا تغيّر أسماءها.
- الأيقونات: `logo.png` و`icon-*.png` و`apple-touch-icon.png`.
- `manifest.webmanifest` و`sitemap.xml` و`robots.txt`.
- `googleeaf37b1f0b3b9f38.html` و`BingSiteAuth.xml` لإثبات الملكية. لا تحذفها.

## صفحات للبحث
`surah/` و`adhkar.html` و`khatmah-dua.html` و`ayat-al-kursi.html` وتنسيقها `pages.css`.
نص القرآن من Tanzil (https://tanzil.net) دون تعديل، عدا فصل البسملة عن الآية الأولى.

`tajweed-function.ts` دالة Supabase لمستمع التجويد.

## القرآن بلغات أخرى
`tr/<لغة>/<سورة>.html` — 114 سورة × 12 لغة (en, fr, es, tr, id, ur, ru, de, bn, fa, ms, pt) مع hreflang وخريطة الموقع. النص العربي من Tanzil، والترجمات من مشروع fawazahmed0/quran-api مع ذكر المترجم في كل صفحة. يُولَّد بسكربت لا يُحفظ في المستودع.

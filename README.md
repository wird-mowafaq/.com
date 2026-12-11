# وِرد د. موفّق رحمه الله

موقع قرآني يعمل كتطبيق ويب: https://wird-mowafaq.github.io/.com/

## الملفات
- `index.html` الموقع كله، و`sw.js` للعمل دون إنترنت (ارفع رقم الإصدار فيه عند كل تعديل).
- `wird-search.js` البحث في الآيات، `quran-downloader.html` صفحة التنزيل، `404.html`.
- `adhan*.mp3` أصوات الأذان. لا تغيّر أسماءها.
- الأيقونات: `logo.png` و`icon-*.png` و`apple-touch-icon.png`.
- `manifest.webmanifest` و`sitemap.xml` و`robots.txt`.
- `googleeaf37b1f0b3b9f38.html` و`BingSiteAuth.xml` لإثبات الملكية. لا تحذفها.

## قاعدة البيانات (Supabase)
`setup.sql` ثم `admin-fix.sql`. إن أعدت تشغيل الأول فشغّل الثاني بعده.
`tajweed-function.ts` دالة Supabase لمستمع التجويد.

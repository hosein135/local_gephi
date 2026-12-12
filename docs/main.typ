#set document(
  title: "مدارهای ISCAS'85 در Gephi",
  author: "gephi-ic",
  description: "راهنمای باز کردن gate netlistهای ISCAS'85 در پنجرهٔ Gephi",
)

#set page(
  paper: "us-letter",
  margin: (x: 2.4cm, y: 2.5cm),
  numbering: "۱",
  number-align: center,
  background: pad(
    10pt,
    rect(
      width: 100%,
      height: 100%,
      stroke: 0.85pt + rgb("#334155"),
    ),
  ),
)

#set text(
  font: ("Parastoo", "Libertinus Serif"),
  size: 14pt,
  lang: "fa",
  dir: rtl,
  hyphenate: false,
)

#set par(justify: true, leading: 0.95em, first-line-indent: 0pt, spacing: 0.9em)
#set heading(numbering: "۱.۱.")
#show heading: it => {
  let size = if it.level == 1 { 18pt } else { 16pt }
  set text(size: size, weight: "bold")
  block(above: 1.4em, below: 0.8em, it)
}
#set list(marker: [•], indent: 1.2em)
#set enum(indent: 1.2em, numbering: "۱.")
#show outline.entry.where(level: 1): it => {
  block(above: 0.55em, below: 0.15em, it)
}
#show raw: set text(dir: ltr, font: ("Parastoo", "Libertinus Serif"))

#let ui(body) = text(dir: ltr, font: ("Parastoo", "Libertinus Serif"), body)

#align(center)[
  #text(size: 22pt, weight: "bold")[مدارهای ISCAS'85 در Gephi]
  #v(0.35em)
  #text(size: 12pt, fill: rgb("#475569"))[راهنمای باز کردن #ui[gate netlist] در پنجرهٔ گفی]
]

#v(0.8em)

#heading(outlined: false, numbering: none)[فهرست مطالب]
#v(0.4em)
#outline(
  title: none,
  indent: 1.2em,
  depth: 2,
)

#pagebreak()

= مقدمه

این پروژه یازده مدار ترکیبی مجموعهٔ #ui[ISCAS'85] را از #ui[gate netlist] می‌خواند، در پایگاه #ui[SQLite] نگه می‌دارد، و همان گراف را با قالب #ui[GEXF 1.3] در برنامهٔ رومیزی #ui[Gephi] باز می‌کند. گفی همان #ui[pkgs.gephi] از #ui[NixOS 25.05] است؛ نسخهٔ آن ۰٫۱۰٫۱ است.

این #ui[gate netlist]ها همان مجموعهٔ سطح گیت هستند که فرانک برگلز و هیدئو فوجیوارا در #ui[ISCAS 1985] منتشر کردند و از آن پس برای آزمون، سنتز و طراحی فیزیکی به کار رفته‌اند. نام کاری هر مدار از مطالعهٔ هنسن، یالچین و هیز و فهرست آزمایشگاه #ui[SPORT] در دانشگاه کالیفرنیای جنوبی آمده است.

مخزن این پروژه این نشانی است:

#align(center)[
  #link("https://github.com/hosein135/local_gephi")[#ui[https://github.com/hosein135/local_gephi]]
]

= باز کردن مدار

کار از پوشهٔ پروژه آغاز می‌شود. برای دیدن مدار آزمون #ui[c17]، این دستور اجرا می‌شود:

#align(center)[
  #block(
    fill: rgb("#f8fafc"),
    stroke: 0.6pt + rgb("#334155"),
    inset: 12pt,
    radius: 4pt,
  )[
    #text(dir: ltr, size: 16pt)[`bash run.sh c17`]
  ]
]

این دستور محیط نیکس را باز می‌کند، پایگاه و فایل‌های #ui[GEXF] را از #ui[gate netlist]های موجود می‌سازد، و مدار #ui[c17] را در پنجرهٔ #ui[Gephi] نشان می‌دهد. #ui[c17] آزمون کوچک با شش گیت #ui[NAND]، پنج ورودی و دو خروجی است. ورودی‌ها در ستون چپ قرار می‌گیرند و گیت‌ها به ترتیب سطح منطقی در ستون‌های بعدی چیده می‌شوند.

= پرونده‌های پایگاه

پرونده‌های خام داخل همین مخزن، در پوشهٔ #ui[database/iscas85/] هستند. هر مدار یک فایل متنی با پسوند #ui[.bench] دارد؛ برای مدار آزمون مسیر #ui[database/iscas85/c17.bench] است. پوشهٔ قدیمی دانشگاه صنعتی تالین دیگر در دسترس نیست، پس همین فایل‌ها منبع پروژه هستند و با هر اجرا دوباره دانلود نمی‌شوند.

سه پایگاه خیلی سبک هم در پوشهٔ #ui[database/lite/] نگه داشته می‌شود. هر کدام یک #ui[.bench]، یک فایل #ui[SQLite] و یک #ui[GEXF] کوچک است:

#table(
  columns: (auto, 1fr),
  align: (center, right),
  stroke: 0.4pt + rgb("#334155"),
  inset: 8pt,
  fill: (_, row) => if row == 0 { rgb("#e2e8f0") } else if calc.odd(row) { rgb("#f8fafc") },
  table.header([*پایگاه*], [*کار*]),
  [#ui[half-adder]], [نیم‌جمع‌کنندهٔ یک‌بیتی],
  [#ui[full-adder]], [تمام‌جمع‌کنندهٔ یک‌بیتی],
  [#ui[mux2]], [مالتی‌پلکسر ۲ به ۱],
)

با #ui[bash run.sh c17]، برنامهٔ #ui[backend/iscas.py] هر فایل #ui[.bench] را خط به خط می‌خواند. خط #ui[INPUT] یک پایهٔ ورودی است، خط #ui[OUTPUT] یک پایهٔ خروجی است، و هر خط دیگر یک گیت است: نام خروجی، نوع گیت، و فهرست ورودی‌ها. سطح منطقی هر گره از روی ورودی‌هایش حساب می‌شود؛ ورودی‌های اولیه سطح صفر دارند و هر گیت یک سطح پس از دیرترین ورودی خود قرار می‌گیرد.

خروجی این خواندن دو جا نوشته می‌شود:

- #ui[database/iscas85.sqlite] پایگاه است. جدول مدارها نام، نقش، شمار ورودی و خروجی و گیت را نگه می‌دارد. جدول گره‌ها نام، گونه (ورودی، گیت یا خروجی)، نوع گیت و سطح منطقی را نگه می‌دارد. جدول سیم‌ها هر اتصال از یک گره به گرهٔ بعد را نگه می‌دارد. اگر این فایل از قبل باشد، از نو ساخته می‌شود.
- #ui[database/gexf/] گراف همان مدارها برای گفی است. برای مدار آزمون فایل #ui[database/gexf/c17.gexf] نوشته می‌شود. رنگ، اندازه و جای هر گره در همین فایل است تا نمای کلی گفی مدار را همان‌طور که چیده شده نشان دهد. یک فایل جدا، #ui[iscas85-catalog.gexf]، یازده مدار را بر اساس بلوکی که پیاده می‌کنند کنار هم می‌گذارد.

پنجرهٔ گفی فایل #ui[c17.gexf] را باز می‌کند. پایگاه #ui[SQLite] برای نگهداریٔ #ui[gate netlist] است و خود گفی آن را نمی‌خواند.

= مدارها

#table(
  columns: (auto, 1fr),
  align: (center, right),
  stroke: 0.4pt + rgb("#334155"),
  inset: 8pt,
  fill: (_, row) => if row == 0 { rgb("#e2e8f0") } else if calc.odd(row) { rgb("#f8fafc") },
  table.header([*مدار*], [*کار*]),
  [#ui[c17]], [آزمون کوچک با شش گیت #ui[NAND]],
  [#ui[c432]], [کنترل‌کنندهٔ وقفه با ۲۷ کانال],
  [#ui[c499]], [مدار تصحیح خطای تک‌بیتی ۳۲ بیتی],
  [#ui[c880]], [واحد حساب ۸ بیتی],
  [#ui[c1355]], [مدار تصحیح خطای تک‌بیتی ۳۲ بیتی],
  [#ui[c1908]], [آشکارساز و تصحیح‌کنندهٔ خطای ۱۶ بیتی],
  [#ui[c2670]], [واحد حساب و کنترل ۱۲ بیتی],
  [#ui[c3540]], [واحد حساب ۸ بیتی],
  [#ui[c5315]], [واحد حساب ۹ بیتی],
  [#ui[c6288]], [ضرب‌کنندهٔ ترکیبی ۱۶ در ۱۶],
  [#ui[c7552]], [جمع‌کنندهٔ ۳۲ بیتی و مقایسه‌کنندهٔ بزرگی],
)

= آنچه در پنجره دیده می‌شود

پس از #ui[bash run.sh c17]، پنجرهٔ #ui[Gephi 0.10.1] همان مدار را نشان می‌دهد. گره‌های ورودی، گیت و خروجی رنگ جدا دارند. پنجرهٔ خوشامد و آگاه‌سازی نسخهٔ تازه خودبه‌خود بسته می‌شوند و تأیید ورود فایل هم بدون کلیک انجام می‌شود تا گراف در نمای کلی رسم شود.

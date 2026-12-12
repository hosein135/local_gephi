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
#set figure(numbering: "۱", supplement: [شکل])
#show figure: set align(center)
#show figure: set block(breakable: false, spacing: 1em)
#show figure.caption: it => {
  set text(size: 11pt)
  it.supplement
  [ ]
  context it.counter.display(it.numbering)
  if it.body != [] {
    [: ]
    it.body
  }
}
#show outline.entry.where(level: 1): it => {
  block(above: 0.55em, below: 0.15em, it)
}
#show raw: set text(dir: ltr, font: ("Parastoo", "Libertinus Serif"))
#show raw.where(block: true): it => block(
  fill: rgb("#f8fafc"),
  stroke: 0.6pt + rgb("#334155"),
  inset: 10pt,
  radius: 4pt,
  width: 100%,
  align(left, it),
)

#let ui(body) = text(dir: ltr, font: ("Parastoo", "Libertinus Serif"), body)
#let pic(path, title, width: 100%) = figure(
  block(
    stroke: 0.7pt + rgb("#334155"),
    inset: 5pt,
    image(path, width: width),
  ),
  caption: title,
  kind: image,
  supplement: [شکل],
)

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

#v(1.2em)
#heading(outlined: false, numbering: none)[فهرست تصاویر]
#v(0.4em)
#outline(
  title: none,
  target: figure.where(kind: image),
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

کار از پوشهٔ پروژه آغاز می‌شود. دستور بدون نام، مدار #ui[c880] را باز می‌کند:

#align(center)[
  #block(
    fill: rgb("#f8fafc"),
    stroke: 0.6pt + rgb("#334155"),
    inset: 12pt,
    radius: 4pt,
  )[
    #text(dir: ltr, size: 16pt)[`bash run.sh`]
  ]
]

این دستور محیط نیکس را باز می‌کند، پایگاه و فایل‌های #ui[GEXF] را از #ui[gate netlist]های موجود می‌سازد، و #ui[c880] را در پنجرهٔ #ui[Gephi] نشان می‌دهد.

برای دیدن گراف دیگر، نام همان پایگاه بعد از #ui[run.sh] نوشته می‌شود. نام، همان نام فایل داخل #ui[database/iscas85/] است، بدون پسوند #ui[.bench]. برای نمونه، کنترل‌کنندهٔ وقفه این‌گونه باز می‌شود:

#align(center)[
  #text(dir: ltr)[`bash run.sh c432`]
]

= پرونده‌های پایگاه

== فایل‌های #ui[.bench]

این پروژه معادلهٔ گیت‌ها را خودش نمی‌سازد. هر مدار یک #ui[gate netlist] منتشرشده از مجموعهٔ #ui[ISCAS'85] است و به‌صورت فایل متنی #ui[.bench] در پوشهٔ #ui[database/iscas85/] نگه داشته می‌شود. پوشهٔ قدیمی دانشگاه صنعتی تالین دیگر در دسترس نیست. رونوشتی که در این مخزن است از این نشانی گرفته شده است:

#align(center)[
  #link("https://github.com/SiddharthaG09/gridlock/tree/master/benchmarks")[#ui[https://github.com/SiddharthaG09/gridlock/tree/master/benchmarks]]
]

برای نمونه، فایل واحد حساب ۸ بیتی این مسیر را دارد:

#align(center)[
  #link("https://raw.githubusercontent.com/SiddharthaG09/gridlock/master/benchmarks/c880.bench")[#ui[https://raw.githubusercontent.com/SiddharthaG09/gridlock/master/benchmarks/c880.bench]]
]

اسکریپت #ui[database/fetch-bench.sh] همان یازده نام را، یکی‌یکی، از یک آینه برمی‌دارد و در #ui[database/iscas85/] می‌نویسد. اگر آینهٔ اول پاسخ ندهد، آینهٔ بعدی را می‌آزماید:

+ #ui[https://computing.ece.vt.edu/~mhsiao/ISCAS85]
+ #ui[https://raw.githubusercontent.com/SiddharthaG09/gridlock/master/benchmarks]
+ #ui[https://raw.githubusercontent.com/ali-sedaghi/Deductive-Fault-Simulation/master/bench_files]

== قالب #ui[.bench] و تعریف #ui[netlist]

فایل #ui[.bench] یک متن ساده است. هر خط یک قطعه از نت‌لیست را تعریف می‌کند. خطی که با #ui[\#] شروع شود توضیح است و خوانده نمی‌شود. خط خالی هم نادیده گرفته می‌شود. سه شکل خط باقی می‌ماند:

#align(center)[
  #text(dir: ltr)[`INPUT(name)`]
]

این خط سیگنال #ui[name] را ورودی اصلی مدار می‌کند. این سیگنال خروجی هیچ گیتی نیست.

#align(center)[
  #text(dir: ltr)[`OUTPUT(name)`]
]

این خط می‌گوید سیگنال #ui[name] یکی از خروجی‌های مدار است. همان نام باید یا ورودی باشد یا خروجی یک گیت.

#align(center)[
  #text(dir: ltr)[`output = GATE(input1, input2, ...)`]
]

این خط یک گیت است. #ui[output] نام سیگنالی است که گیت می‌سازد. #ui[GATE] نوع گیت است، مانند #ui[AND]، #ui[NAND]، #ui[OR]، #ui[NOR]، #ui[XOR]، #ui[XNOR]، #ui[NOT] یا #ui[BUFF]. نام‌های داخل پرانتز سیگنال‌هایی هستند که به ورودی گیت می‌رسند. هر کدام از این نام‌ها یک سیم است: از آن سیگنال به #ui[output].

نت‌لیست یعنی همین فهرست. مدار با نام سیگنال‌ها به هم وصل می‌شود، نه با رسم شکل. کوچک‌ترین مدار مجموعه، #ui[c17]، این‌گونه نوشته شده است:

```
INPUT(1)
INPUT(2)
INPUT(3)
INPUT(6)
INPUT(7)

OUTPUT(22)
OUTPUT(23)

10 = NAND(1, 3)
11 = NAND(3, 6)
16 = NAND(2, 11)
19 = NAND(11, 7)
22 = NAND(10, 16)
23 = NAND(16, 19)
```

اینجا ۱، ۲، ۳، ۶ و ۷ ورودی‌اند. ۲۲ و ۲۳ خروجی‌اند. خط #ui[10 = NAND(1, 3)] یعنی گیت #ui[NAND] با دو ورودی ۱ و ۳، و خروجی به نام ۱۰. خط‌های بعد از سیگنال‌های ساخته‌شدهٔ قبلی هم استفاده می‌کنند؛ مثلاً ۱۶ از ۱۱ ساخته می‌شود و ۱۱ خودش خروجی یک #ui[NAND] است.

== ساخت #ui[SQLite] و #ui[GEXF] از روی #ui[.bench]

فایل #ui[database/iscas85.sqlite] دانلود نشده است و نشانی دانلود ندارد. هنگام #ui[bash run.sh]، برنامهٔ #ui[backend/iscas.py] هر یازده فایل #ui[.bench] را می‌خواند و این پایگاه را از نو می‌نویسد. برای هر خط گیت، یک گره به نام خروجی گیت ساخته می‌شود و به ازای هر نام داخل پرانتز یک سیم از آن نام به خروجی گیت ثبت می‌شود. سطح منطقی هم همین‌جا حساب می‌شود: ورودی‌های اصلی سطح صفر دارند و سطح هر گیت یکی بیشتر از دیرترین ورودی آن است. در #ui[c17]، گیت ۱۰ و ۱۱ سطح ۱ هستند، ۱۶ و ۱۹ سطح ۲، و ۲۲ و ۲۳ سطح ۳.

در پایگاه سه جدول پر می‌شود:

- #ui[circuits]: یک ردیف برای هر مدار، با نام، نقش، و شمار ورودی، خروجی، گیت و سیم.
- #ui[nodes]: یک ردیف برای هر سیگنال، با نام، گونه (#ui[input] یا #ui[gate] یا #ui[output])، نوع گیت، و سطح منطقی.
- #ui[wires]: یک ردیف برای هر سیم، با نام مبدأ و نام مقصد.

گفی این فایل را باز نمی‌کند. این پایگاه نت‌لیست را برای خود برنامه نگه می‌دارد.

بلافاصله بعد از همان خواندن، برای هر مدار یک فایل #ui[.gexf] در #ui[database/gexf/] نوشته می‌شود. هر ردیف #ui[nodes] یک گره #ui[XML] می‌شود و هر ردیف #ui[wires] یک یال. جای افقی گره از سطح منطقی می‌آید: سطح صفر در چپ است و هر سطح ۸۰ واحد به راست می‌رود. گره‌های یک سطح روی یک ستون، با فاصلهٔ عمودی، چیده می‌شوند. ورودی آبی، گیت قرمز و خروجی سبز است. برچسب گره برای گیت، نام سیگنال به‌علاوهٔ نوع گیت است، مانند #ui[10 NAND].

== قالب #ui[.gexf]

#ui[GEXF] قالب #ui[XML] تبادل گراف است. نسخهٔ این پروژه ۱٫۳ است، همان نسخه‌ای که #ui[Gephi 0.10.1] می‌نویسد. یک فایل #ui[.gexf] شکل متنی گیت‌ها نیست. ساختار آن این بخش‌هاست:

- #ui[meta]: عنوان و توضیح مدار.
- #ui[graph]: گراف ثابت و جهت‌دار. جهت هر یال از سیگنال ورودی به خروجی گیت است.
- #ui[attributes]: ستون‌های اضافهٔ گره، یعنی #ui[kind] و #ui[gate] و #ui[rank].
- #ui[nodes]: شناسه، برچسب، مقدار همان ستون‌ها، و ظاهر گره (#ui[viz:position]، #ui[viz:size]، #ui[viz:color]).
- #ui[edges]: شناسهٔ یال و دو سر آن، #ui[source] و #ui[target].

#ui[.bench] فقط معادله‌ها را دارد و رنگ و مختصات ندارد. #ui[.gexf] همان اتصال‌ها را به گراف قابل‌نمایش تبدیل می‌کند و گفی همین فایل را باز می‌کند.

#ui[c880] واحد حساب ۸ بیتی است. متن خام آن #ui[database/iscas85/c880.bench] است: ۶۰ ورودی، ۲۶ خروجی و ۳۸۳ گیت. از همین متن یک ردیف در #ui[database/iscas85.sqlite] و فایل #ui[database/gexf/c880.gexf] ساخته می‌شود. چون پیش‌فرض برنامه همین مدار است، #ui[bash run.sh] بدون نام اضافه همان #ui[c880.gexf] را در گفی باز می‌کند. فایل #ui[iscas85-catalog.gexf] خود یک مدار نیست؛ یازده مدار را بر اساس بلوکی که پیاده می‌کنند کنار هم می‌گذارد و با نوشتن #ui[iscas85-catalog] بعد از #ui[run.sh] باز می‌شود.

= مدارها

#table(
  columns: (auto, 1fr),
  align: (center, right),
  stroke: 0.4pt + rgb("#334155"),
  inset: 8pt,
  fill: (_, row) => if row == 0 { rgb("#e2e8f0") } else if row == 4 { rgb("#e0f2fe") } else if calc.odd(row) { rgb("#f8fafc") },
  table.header([*مدار*], [*کار*]),
  [#ui[c17.bench]], [آزمون کوچک: ۵ ورودی، ۲ خروجی، ۶ گیت #ui[NAND].],
  [#ui[c432.bench]], [کنترل‌کنندهٔ وقفه با ۲۷ کانال: ۳۶ ورودی، ۷ خروجی، ۱۶۰ گیت.],
  [#ui[c499.bench]], [تصحیح خطای تک‌بیتی ۳۲ بیتی: ۴۱ ورودی، ۳۲ خروجی، ۲۰۲ گیت.],
  [#ui[c880.bench]], [واحد حساب ۸ بیتی: ۶۰ ورودی، ۲۶ خروجی، ۳۸۳ گیت. پیش‌فرض #ui[bash run.sh].],
  [#ui[c1355.bench]], [تصحیح خطای تک‌بیتی ۳۲ بیتی: ۴۱ ورودی، ۳۲ خروجی، ۵۴۶ گیت.],
  [#ui[c1908.bench]], [آشکارساز و تصحیح‌کنندهٔ خطای ۱۶ بیتی: ۳۳ ورودی، ۲۵ خروجی، ۸۸۰ گیت.],
  [#ui[c2670.bench]], [واحد حساب و کنترل ۱۲ بیتی: ۲۳۳ ورودی، ۱۴۰ خروجی، ۱۱۹۳ گیت.],
  [#ui[c3540.bench]], [واحد حساب ۸ بیتی: ۵۰ ورودی، ۲۲ خروجی، ۱۶۶۹ گیت.],
  [#ui[c5315.bench]], [واحد حساب ۹ بیتی: ۱۷۸ ورودی، ۱۲۳ خروجی، ۲۳۰۷ گیت.],
  [#ui[c6288.bench]], [ضرب‌کنندهٔ ترکیبی ۱۶ در ۱۶: ۳۲ ورودی، ۳۲ خروجی، ۲۴۱۶ گیت.],
  [#ui[c7552.bench]], [جمع‌کنندهٔ ۳۲ بیتی و مقایسه‌کنندهٔ بزرگی: ۲۰۷ ورودی، ۱۰۸ خروجی، ۳۵۱۲ گیت.],
)

= آنچه در پنجره دیده می‌شود

پس از #ui[bash run.sh]، پنجرهٔ #ui[Gephi 0.10.1] مدار #ui[c880] را نشان می‌دهد. گره‌های ورودی، گیت و خروجی رنگ جدا دارند و نام هر گره، از جمله نوع گیت، روی آن نوشته می‌شود. پنجرهٔ خوشامد و آگاه‌سازی نسخهٔ تازه خودبه‌خود بسته می‌شوند. @fig-c880 خروجی همین دستور است: ۴۴۳ گره و ۷۲۹ یال، با برچسب‌هایی مانند #ui[500 NAND].

#pic(
  "assets/c880-gephi.jpg",
  [خروجی #ui[bash run.sh]: گراف #ui[c880] در نمای کلی #ui[Gephi 0.10.1]],
  width: 100%,
) <fig-c880>

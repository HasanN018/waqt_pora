# ওয়াক্ত ও পড়া (Waqt & Pora)

**১০০% ফ্রি, অফলাইন, ওপেন-সোর্স এবং কোনো API Key ছাড়া** নামাজের সময়সূচি ও পড়ার রুটিনের এলার্ম অ্যাপ (Flutter Android)।

## সরাসরি APK ডাউনলোড (মোবাইল থেকে এক ট্যাপে)

- **আধুনিক Android ফোন (64-bit / arm64, 30.5 MB):** [waqt-pora-arm64.apk ডাউনলোড করুন](https://github.com/HasanN018/waqt_pora/raw/apk/waqt-pora-arm64.apk)
- **পুরোনো Android ফোন (32-bit / armeabi-v7a, 26.5 MB):** [waqt-pora-arm32.apk ডাউনলোড করুন](https://github.com/HasanN018/waqt_pora/raw/apk/waqt-pora-arm32.apk)

## মূল ফিচারসমূহ

- **জিরো-API অফলাইন ছবি স্ক্যান (Tesseract OCR):**
  - `ben.traineddata` ও `eng.traineddata` অ্যাপের ভেতরেই বান্ডেল করা (`assets/tessdata/`) — কোনো Gemini/OpenAI বা ক্লাউড API লাগবে না, কোনো খরচ নেই।
  - ছবি পরিষ্কার করতে ইন-অ্যাপ প্রিপ্রসেসিং (Grayscale, Contrast boost, High-contrast binarization)।
  - বাংলা (`০–৯`) ও ইংরেজি সংখ্যা, আজান ও জামাতের সময়, শনি–শুক্রের পড়ার রুটিন অটো পার্সিং।
  - সেভ করার আগে **যাচাই ও এডিট প্রিভিউ** — কোন কোন ওয়াক্ত বা বিষয় চালু থাকবে তা টিক দিয়ে বাছাই করা যায়।
- **অফলাইন নামাজের সময় গণনা (`adhan`):**
  - ছবি ছাড়াই বাংলাদেশের ১২টি প্রধান জেলার (ঢাকা, চট্টগ্রাম, রাজশাহী, খুলনা, সিলেট, বরিশাল, রংপুর, ময়মনসিংহ, কুমিল্লা, বগুড়া, কক্সবাজার, নোয়াখালী) সময় অফলাইনে গণনা।
  - হানাফি/শাফি মাজহাব এবং আজান থেকে জামাতের ব্যবধান সেট করার সুবিধা।
- **সিলেক্টিভ এলার্ম ও প্রোফাইল মোড:**
  - প্রতিটি ওয়াক্ত ও প্রতিটি বিষয়ের পাশে আলাদা `ON/OFF` সুইচ।
  - প্রোফাইল মোড: *সাধারণ দিন*, *পরীক্ষা মোড*, *শুক্রবার মোড*, *রমজান মোড*।
  - আজানের সময় নাকি জামাতের সময় এলার্ম বাজবে — এক ট্যাপে বদলানো যায়।
- **নামাজ ও পড়ার সময়ের সংঘর্ষ (Conflict) সনাক্তকরণ:**
  - পড়ার সময় নামাজের ওয়াক্তের সাথে মিলে গেলে সতর্কবার্তা ও এক ক্লিকে নামাজের পরে সরানোর প্রস্তাব।
- **ফজর অংক চ্যালেঞ্জ ও ফোকাস টাইমার:**
  - ঘুমে এলার্ম বন্ধ না হওয়ার জন্য সহজ অংক সমাধান করে বন্ধ করার মোড।
  - প্রতিটি পড়ার বিষয়ের জন্য বিল্ট-ইন পোমোডোরো ফোকাস টাইমার।
- **QR / JSON অফলাইন রুটিন শেয়ার:**
  - একজন রুটিন তৈরি/স্ক্যান করে QR কোড বা JSON কোড দিলে বন্ধু বা ক্লাসের সবাই ভুল ছাড়া ইমপোর্ট করতে পারে।

## কীভাবে চালাবেন / বিল্ড করবেন

কোনো API Key বা `.env` ফাইলের প্রয়োজন নেই!

```bash
flutter pub get
flutter test
flutter build apk --release
```

## ওপেন-সোর্স উপাদানসমূহ

- [Flutter](https://flutter.dev/)
- [tesseract_ocr](https://pub.dev/packages/tesseract_ocr) + [tessdata_fast](https://github.com/tesseract-ocr/tessdata_fast) (`ben.traineddata`, `eng.traineddata` — Apache 2.0)
- [adhan](https://pub.dev/packages/adhan) (অফলাইন নামাজের সময় গণনা)
- [flutter_local_notifications](https://pub.dev/packages/flutter_local_notifications) (Android Exact Alarms)
- [qr_flutter](https://pub.dev/packages/qr_flutter) (অফলাইন QR শেয়ারিং)

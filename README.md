# Ultra Edits — Flutter প্রজেক্ট

"Edit Without Limits" — ভিডিও/ছবি, টেক্সট, স্টিকার, মিউজিক, এফেক্ট ও ট্রানজিশনসহ একটি সিম্পল এডিটর UI (সম্পূর্ণ Dart কোড `lib/main.dart`-এ)।

## ফোল্ডার
```
ultra_edits/
├── pubspec.yaml
├── lib/main.dart
├── test/widget_test.dart
├── analysis_options.yaml
└── create_platforms.sh   # flutter create + pub get
```

`android/`, `ios/`, `web/` ডিরেক্টরিগুলো ইচ্ছে করেই দেওয়া হয়নি — সেগুলোর জন্য Flutter SDK প্রয়োজন, যা এই Android/Termux পরিবেশে ইনস্টল করা নেই।

## চালানোর নিয়ম (Flutter SDK থাকা মেশিনে)
```bash
cd ultra_edits
bash create_platforms.sh     # atau: flutter create --project-name ultra_edits --org com.example . && flutter pub get
flutter run                  # device / emulator
flutter build apk            # APK বানাতে
```

## কী করা যায়
- গ্যালারি/ক্যামেরা থেকে ভিডিও ও ছবি যোগ করা; ক্লিপ বদলানো
- টাইমলাইনে Video / Text / Music / FX ট্র্যাক, ক্লিপ সিলেক্ট ও ট্রানজিশন বাছাই
- টেক্সট ও স্টিকার প্রিভিউতে টেনে বসানো
- Undo/Redo, লেয়ার উপর/নিচে, ডিলিট, প্লেব্যাক স্পিড
- Blur / VHS / Glitch / Vintage / Grain / Cinematic ভিজ্যুয়াল ফিল্টার
- Export বাটন (বর্তমানে **ডেমো প্রগ্রেস**, প্রকৃত ভিডিও ফাইল তৈরি হয় না)

## পরবর্তী কাজ (যদি চান)
প্রকৃত export-এর জন্য `ffmpeg_kit_flutter_new` বা `video_compress` যোগ করে timeline-অনুযায়ী ভিডিও রেন্ডার করা যাবে; মিউজিক ট্র্যাক এখন শুধু লেবেল, `audioplayers` যোগ করে চালানো যাবে।

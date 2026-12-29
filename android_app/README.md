# Nhắc Hạn (Android)

App Flutter nhắc các khoản định kỳ và ngày hết hạn. App không có server và không gửi dữ liệu đi đâu; Android có thể tự sao lưu dữ liệu app vào tài khoản Google của bạn.

- Kiểm tra: `flutter analyze && flutter test`
- Tạo APK: `flutter build apk --release`, hoặc lấy tệp `NhacHan-apk` trong lần chạy **Build Android** trên GitHub Actions.

APK được ký bằng `android/app/sideload.keystore`, một khóa công khai chỉ để cài lên máy mình. Khi phát hành lên Google Play phải tạo khóa riêng và không đưa lên repo.

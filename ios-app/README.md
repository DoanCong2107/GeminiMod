# Gemini ASCII — iPhone XS Native Wrapper App (.ipa)

App iOS mini (`SwiftUI` + `WKWebView`) bọc `https://gemini.google.com/app` ở chế độ toàn màn hình cho **iPhone XS**, tích hợp sẵn toàn bộ **109 theme ASCII v2.0.2**, tự nhuộm thanh tai thỏ theo màu theme, rung Haptic phản hồi, nút tròn nổi hít cạnh, bảng trượt đáy chuẩn iOS, và tự ẩn banner "Mở trong ứng dụng Gemini".

## Cách build ra file `.ipa` miễn phí bằng GitHub Actions (không cần Mac)

1. Tạo một repository mới trên [GitHub](https://github.com/new) (chọn **Public** hoặc **Private** đều được, đặt tên ví dụ `gemini-ascii-ios`).
2. Đẩy toàn bộ nội dung bên trong thư mục `D:\gemini-ascii-wallpapers\ios-app` lên nhánh `main` của repo đó:
   ```powershell
   cd D:\gemini-ascii-wallpapers\ios-app
   git init
   git add .
   git commit -m "Initial Gemini ASCII iPhone XS app"
   git branch -M main
   git remote add origin https://github.com/<TEN_GITHUB_CUA_BAN>/gemini-ascii-ios.git
   git push -u origin main
   ```
3. Mở tab **Actions** trên repo GitHub của bạn → chờ khoảng **2–3 phút** cho workflow **Build Gemini ASCII iPhone XS IPA** chạy xong (dấu tích xanh).
4. Bấm vào lần chạy vừa xong → kéo xuống mục **Artifacts** → tải **GeminiASCII-iPhoneXS-IPA** về máy tính và giải nén lấy file `GeminiASCII-iPhoneXS.ipa`.

## Cách cài file `.ipa` lên iPhone XS
- **Cách 1 (dễ nhất trên Windows): Sideloadly**
  1. Cài [Sideloadly](https://sideloadly.io/) + iTunes (bản từ web Apple, không phải Microsoft Store) trên Windows.
  2. Cắm cáp iPhone XS vào PC → mở Sideloadly → kéo thả `GeminiASCII-iPhoneXS.ipa` vào → nhập Apple ID → bấm **Start**.
  3. Trên iPhone XS: vào **Cài đặt → Cài đặt chung → Quản lý VPN & Thiết bị** → bấm **Tin cậy (Trust)** Apple ID của bạn (và bật **Chế độ nhà phát triển** trong *Quyền riêng tư & Bảo mật* nếu iOS 16+ yêu cầu).
- **Cách 2: AltStore / SideStore / TrollStore**
  - Mở trực tiếp file `GeminiASCII-iPhoneXS.ipa` bằng AltStore / SideStore / TrollStore để cài và tự gia hạn (hoặc cài vĩnh viễn nếu máy hỗ trợ TrollStore).

## Cập nhật theme sau này
Nếu bạn sửa thêm theme ở thư mục gốc `D:\gemini-ascii-wallpapers`, chỉ cần chạy:
```powershell
node D:\gemini-ascii-wallpapers\ios-app\sync-bundle.cjs
```
rồi `git add . && git commit -m "Update themes" && git push` để GitHub tự build lại file `.ipa` mới!

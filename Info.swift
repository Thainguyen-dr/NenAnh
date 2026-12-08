import SwiftUI

let appVersion = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "2.2"
let founder = "ĐỖ QUỐC THÁI NGUYÊN"
let copyrightLine = "© 2026 Đỗ Quốc Thái Nguyên. Bảo lưu mọi quyền."

struct Changelog { let version: String; let title: String; let items: [String] }
let changelog: [Changelog] = [
    .init(version: "2.2", title: "Tách ảnh & cắt lưới", items: [
        "Chế độ Tách ảnh: lấy riêng từng tấm hình trong PDF hoặc trong trang ảnh.",
        "Chế độ Tách sản phẩm: cắt từng khối ảnh + chữ + giá trên trang catalogue.",
        "Chế độ Cắt lưới: chia ảnh thành 2 cột, 2 hàng, 3 cột, 2×2, 3×3.",
        "Ảnh tách ra vẫn chọn được kích cỡ và định dạng; lưu trong thư mục “Đã tách”.",
    ]),
    .init(version: "2.1", title: "Hướng dẫn & Bản quyền", items: [
        "Thêm Hướng dẫn sử dụng ngay trong app (nút ? ở góc trên).",
        "Thêm Điều khoản sử dụng và trang Giới thiệu, bản quyền tác giả.",
        "Bấm vào số phiên bản để xem có gì mới.",
        "Tự động cập nhật: có bản mới thì app tự tải, cài và mở lại (bật/tắt trong mục Giới thiệu).",
    ]),
    .init(version: "2.0", title: "Lumora ra mắt", items: [
        "Đổi tên thành Lumora, logo và giao diện mới.",
        "Kéo thả ảnh, PDF, thư mục; xem trước ảnh.",
        "Xuất nhiều định dạng cùng lúc, chỉnh chất lượng nén.",
    ]),
    .init(version: "1.1", title: "Bung PDF", items: ["Bung PDF thành từng ảnh.", "Thêm AVIF, TIFF, GIF, BMP, PSD."]),
]

struct Para: Identifiable { let id = UUID(); let head: String; let body: String }

let guideSteps: [Para] = [
    .init(head: "1. Thêm tệp", body: "Kéo ảnh, file PDF hoặc cả thư mục thả vào khung lớn. Hoặc bấm “Chọn tệp…”. Có thể thả tiếp để thêm; rê chuột lên ảnh và bấm ✕ để bỏ bớt."),
    .init(head: "Chọn chế độ", body: "Chuyển đổi: giữ nguyên cả ảnh (PDF thì mỗi trang một ảnh). Tách ảnh: lấy riêng từng tấm hình nằm trong PDF/trang ảnh, bỏ chữ. Tách sản phẩm: cắt từng khối ảnh + tên + giá trên trang catalogue. Cắt lưới: chia đều ảnh thành 2 cột, 2 hàng, 3 cột, 2×2 hoặc 3×3 (đăng ghép mạng xã hội). Ảnh tách ra nằm trong thư mục “Đã tách”, đặt tên theo thứ tự đọc (trái→phải, trên→xuống)."),
    .init(head: "2. Chọn định dạng", body: "Bấm vào một hoặc nhiều ô định dạng. Mỗi định dạng được chọn sẽ xuất ra một bản. Muốn nhẹ nhất: AVIF hoặc HEIC. Gửi cho người khác, đăng web: JPEG. Cần nền trong suốt: PNG."),
    .init(head: "3. Chọn kích cỡ", body: "Nhỏ = cạnh dài 640 px (gửi tin nhắn, xem trên điện thoại). Vừa = 1280 px (đăng mạng xã hội). Lớn = 1920 px (trình chiếu). Gốc = giữ nguyên kích thước. Ảnh nhỏ hơn mức chọn sẽ không bị phóng to."),
    .init(head: "4. Chỉnh chất lượng", body: "Kéo về phía “Nhẹ” để file nhỏ hơn, về phía “Đẹp” để ảnh nét hơn. Mặc định 70% là cân bằng tốt. Chỉ áp dụng cho JPEG, HEIC, AVIF."),
    .init(head: "5. Bắt đầu", body: "Bấm “Bắt đầu xử lý”. Xong app báo số ảnh và dung lượng giảm bao nhiêu. Bấm “Mở thư mục” để xem kết quả."),
    .init(head: "Kết quả nằm ở đâu?", body: "Trong thư mục “Đã nén” ngay cạnh tệp gốc. File PDF có thêm thư mục con mang tên file, mỗi trang là một ảnh (…-01, …-02). Tệp gốc luôn được giữ nguyên."),
    .init(head: "Cập nhật", body: "Lumora tự kiểm tra bản mới khi mở và vài giờ một lần. Có bản mới thì app tự tải, cài rồi mở lại (nếu đang xử lý ảnh thì chờ xong mới cập nhật). Bật/tắt và kiểm tra thủ công trong nút ⓘ Giới thiệu."),
    .init(head: "Mẹo", body: "Có thể kéo tệp thả thẳng lên biểu tượng Lumora ở Dock. Định dạng TIFF, BMP, PSD không nén nên file sẽ nặng hơn gốc."),
]

let terms: [Para] = [
    .init(head: "1. Bản quyền", body: "Lumora (bao gồm tên, logo, giao diện và mã nguồn) thuộc quyền sở hữu của tác giả \(founder). Mọi quyền được bảo lưu."),
    .init(head: "2. Quyền sử dụng", body: "Bạn được dùng Lumora miễn phí cho mục đích cá nhân và công việc. Bạn được chia sẻ bản cài đặt gốc kèm nguyên tên tác giả."),
    .init(head: "3. Điều không được làm", body: "Không bán lại, cho thuê, đổi tên, gỡ thông tin tác giả, hoặc phát hành lại Lumora (hay bản sửa đổi) dưới tên khác khi chưa có sự đồng ý bằng văn bản của tác giả."),
    .init(head: "4. Quyền riêng tư", body: "Lumora xử lý mọi tệp hoàn toàn trên máy của bạn. App không tải ảnh lên mạng, không thu thập hay gửi đi bất kỳ dữ liệu cá nhân nào."),
    .init(head: "5. Trách nhiệm của người dùng", body: "Bạn tự chịu trách nhiệm về quyền sử dụng hợp pháp đối với ảnh và tài liệu mình xử lý bằng Lumora."),
    .init(head: "6. Giới hạn trách nhiệm", body: "Lumora được cung cấp “nguyên trạng”. App không sửa hay xoá tệp gốc, nhưng bạn nên sao lưu dữ liệu quan trọng. Tác giả không chịu trách nhiệm cho mất mát phát sinh từ việc sử dụng phần mềm."),
    .init(head: "7. Thay đổi điều khoản", body: "Điều khoản có thể được cập nhật theo phiên bản mới. Tiếp tục sử dụng nghĩa là bạn đồng ý với điều khoản hiện hành."),
]

// MARK: - Khung bảng chung
struct SheetFrame<Content: View>: View {
    let title: String
    let subtitle: String?
    let button: String
    let action: () -> Void
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 22, weight: .semibold, design: .serif)).foregroundStyle(goldGrad)
                if let s = subtitle { Text(s).font(.system(size: 12)).foregroundColor(.txt2) }
            }.padding(.horizontal, 28).padding(.top, 26).padding(.bottom, 14)
            Divider().overlay(Color.line)
            ScrollView { VStack(alignment: .leading, spacing: 16) { content() }.padding(28) }
            Divider().overlay(Color.line)
            HStack {
                Text(copyrightLine).font(.system(size: 10.5)).foregroundColor(.white.opacity(0.35))
                Spacer()
                Button(action: action) {
                    Text(button).font(.system(size: 13, weight: .semibold)).foregroundColor(Color(hex: 0x1A140C))
                        .padding(.horizontal, 22).padding(.vertical, 9)
                        .background(Capsule().fill(goldGrad))
                }.buttonStyle(.plain).keyboardShortcut(.defaultAction)
            }.padding(.horizontal, 28).padding(.vertical, 16)
        }
        .frame(width: 540, height: 620)
        .background(LinearGradient(colors: [.bg1, .bg2], startPoint: .top, endPoint: .bottom))
        .preferredColorScheme(.dark)
    }
}

struct ParaList: View {
    let items: [Para]
    var body: some View {
        ForEach(items) { p in
            VStack(alignment: .leading, spacing: 5) {
                Text(p.head).font(.system(size: 13.5, weight: .semibold)).foregroundColor(.gold1)
                Text(p.body).font(.system(size: 12.5)).foregroundColor(.white.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true).lineSpacing(2.5)
            }
        }
    }
}

struct GuideSheet: View {
    @EnvironmentObject var s: Store
    var body: some View {
        SheetFrame(title: "Hướng dẫn sử dụng", subtitle: "Lumora \(appVersion) · nén & chuyển đổi ảnh hàng loạt", button: "Đã hiểu", action: { s.sheet = nil }) {
            ParaList(items: guideSteps)
        }
    }
}

struct TermsSheet: View {
    @EnvironmentObject var s: Store
    let firstRun: Bool
    @AppStorage("acceptedTermsVersion") var accepted = ""
    var body: some View {
        SheetFrame(title: firstRun ? "Chào mừng đến với Lumora" : "Điều khoản sử dụng",
                   subtitle: firstRun ? "Vui lòng đọc và đồng ý với điều khoản trước khi sử dụng." : "Áp dụng cho Lumora \(appVersion)",
                   button: firstRun ? "Tôi đồng ý" : "Đóng",
                   action: { accepted = "1"; s.sheet = nil }) {
            ParaList(items: terms)
            if firstRun {
                Button("Không đồng ý — thoát app") { NSApp.terminate(nil) }
                    .buttonStyle(.plain).font(.system(size: 11.5)).foregroundColor(.txt2).padding(.top, 6)
            }
        }
        .interactiveDismissDisabled(firstRun)
    }
}

struct AboutSheet: View {
    @EnvironmentObject var s: Store
    var body: some View {
        SheetFrame(title: "Giới thiệu", subtitle: nil, button: "Đóng", action: { s.sheet = nil }) {
            VStack(spacing: 10) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 110, height: 110)
                Text("Lumora").font(.system(size: 30, weight: .semibold, design: .serif)).foregroundStyle(goldGrad)
                Text("Phiên bản \(appVersion)").font(.system(size: 12)).foregroundColor(.txt2)
            }.frame(maxWidth: .infinity)
            VStack(spacing: 4) {
                Text("NGƯỜI SÁNG LẬP & TÁC GIẢ").font(.system(size: 10, weight: .semibold)).tracking(1.6).foregroundColor(.txt2)
                Text(founder).font(.system(size: 17, weight: .semibold, design: .serif)).foregroundStyle(goldGrad)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.card))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.line))
            Text("Lumora giúp nén và chuyển đổi ảnh hàng loạt, bung file PDF thành ảnh. Mọi thao tác chạy hoàn toàn trên máy của bạn, không tải dữ liệu lên mạng.")
                .font(.system(size: 12.5)).foregroundColor(.white.opacity(0.8)).lineSpacing(2.5)
                .fixedSize(horizontal: false, vertical: true)
            Text(copyrightLine + " Lumora, tên và logo Lumora là tài sản của tác giả. Nghiêm cấm sao chép, bán lại hoặc phát hành lại dưới tên khác khi chưa được phép.")
                .font(.system(size: 11.5)).foregroundColor(.txt2).lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            UpdateBox()
            HStack(spacing: 10) {
                Button { s.sheet = .terms } label: { Label("Điều khoản sử dụng", systemImage: "doc.text") }.buttonStyle(Ghost())
                Button { s.sheet = .guide } label: { Label("Hướng dẫn", systemImage: "questionmark.circle") }.buttonStyle(Ghost())
                Button { s.sheet = .whatsNew } label: { Label("Có gì mới", systemImage: "sparkles") }.buttonStyle(Ghost())
            }
        }
    }
}

struct WhatsNewSheet: View {
    @EnvironmentObject var s: Store
    var body: some View {
        SheetFrame(title: "Có gì mới", subtitle: "Lumora \(appVersion)", button: "Đã hiểu", action: { s.sheet = nil }) {
            ForEach(changelog, id: \.version) { c in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text("v\(c.version)").font(.system(size: 11, weight: .bold)).foregroundColor(Color(hex: 0x1A140C))
                            .padding(.horizontal, 8).padding(.vertical, 3).background(Capsule().fill(goldGrad))
                        Text(c.title).font(.system(size: 13.5, weight: .semibold))
                    }
                    ForEach(c.items, id: \.self) { i in
                        Text("•  " + i).font(.system(size: 12.5)).foregroundColor(.white.opacity(0.8))
                    }
                }
            }
        }
    }
}

struct UpdateBox: View {
    @ObservedObject var u = Updater.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("CẬP NHẬT").font(.system(size: 10, weight: .semibold)).tracking(1.6).foregroundColor(.txt2)
            Toggle(isOn: $u.auto) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tự động cập nhật").font(.system(size: 13, weight: .medium))
                    Text("Có bản mới thì tự cài và mở lại app").font(.system(size: 11)).foregroundColor(.txt2)
                }
            }.toggleStyle(.switch).tint(.gold2)
            HStack {
                Text(u.statusText).font(.system(size: 11.5)).foregroundColor(.white.opacity(0.75))
                Spacer()
                if case .available = u.state, !u.auto {
                    Button("Cập nhật ngay") { u.installWhenIdle() }.buttonStyle(Ghost())
                } else {
                    Button("Kiểm tra cập nhật") { u.check(silent: false) }.buttonStyle(Ghost())
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.card))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.line))
    }
}

import PhotosUI
import SwiftUI
import UIKit

/// 封存一颗新胶囊：标题、情绪标签、2000 字信、解锁时间，选填一张图片（Pro）。
struct ComposerView: View {
    @EnvironmentObject private var store: CapsuleStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var clock: NetworkClock
    @EnvironmentObject private var notifier: SealNotifier
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var mood: MoodTag = .futureSelf
    @State private var letter = ""
    @State private var unlockAt = Date().addingTimeInterval(365 * 86_400)
    @State private var quick: QuickUnlock? = .year
    @State private var photoItem: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var preview: UIImage?
    @State private var showPaywall = false
    @State private var errorMessage: String?
    @State private var sealResult: SealResult?
    @FocusState private var focus: Field?

    private enum Field: Hashable { case title, letter }

    private enum QuickUnlock: String, CaseIterable, Identifiable {
        case month, hundredDays, year, custom
        var id: String { rawValue }
        var label: String {
            switch self {
            case .month: return "1 个月后"
            case .hundredDays: return "100 天后"
            case .year: return "1 年后"
            case .custom: return "自定义"
            }
        }
    }

    private var minUnlock: Date { clock.now().addingTimeInterval(5) }

    /// 手动改日期就取消快捷按钮的高亮；快捷按钮自己写 `unlockAt`，不走这个绑定。
    private var unlockBinding: Binding<Date> {
        Binding(get: { unlockAt },
                set: { newValue in
                    unlockAt = newValue
                    quick = nil
                })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    titleField
                    moodField
                    letterField
                    unlockField
                    imageField
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.wax)
                    }
                    if clock.isOffline {
                        offlineNote
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(Theme.paper.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                sealBar
            }
            .navigationTitle("封存一颗新胶囊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(Theme.ink2)
                }
            }
            .overlay {
                if let sealResult {
                    SealFlashView(result: sealResult)
                        .transition(.opacity)
                }
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView(reason: "图片附件是 Pro 功能")
            }
            .onChange(of: photoItem) { _, item in
                loadPhoto(item)
            }
            .onChange(of: letter) { _, value in
                if value.count > 2000 {
                    letter = String(value.prefix(2000))
                }
            }
        }
    }

    // MARK: - 字段

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 7) {
            fieldLabel("标题", hint: "到期前只能看到它")
            TextField("例如：给一年后的你", text: $title)
                .font(.system(size: 16))
                .foregroundStyle(Theme.ink)
                .focused($focus, equals: .title)
                .submitLabel(.next)
                .onSubmit { focus = .letter }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .background(fieldBackground)
                .onChange(of: title) { _, value in
                    if value.count > 40 {
                        title = String(value.prefix(40))
                    }
                }
        }
    }

    private var moodField: some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldLabel("情绪标签", hint: nil)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 7)], spacing: 7) {
                ForEach(MoodTag.allCases) { tag in
                    Button {
                        mood = tag
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tag.symbol)
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(tag.label)
                                .font(.system(size: 12.5, weight: .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .foregroundStyle(mood == tag ? Theme.paper : Theme.ink2)
                        .background(RoundedRectangle(cornerRadius: 11).fill(mood == tag ? Theme.ink : Theme.card))
                        .overlay(
                            RoundedRectangle(cornerRadius: 11)
                                .stroke(mood == tag ? Color.clear : Theme.line, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var letterField: some View {
        VStack(alignment: .leading, spacing: 7) {
            fieldLabel("写给未来的信", hint: "\(letter.count) / 2000")
            ZStack(alignment: .topLeading) {
                if letter.isEmpty {
                    Text("写下此刻的想法、承诺，或者只想对那个人说的话……")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.muted.opacity(0.75))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $letter)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.ink)
                    .scrollContentBackground(.hidden)
                    .focused($focus, equals: .letter)
                    .frame(minHeight: 168)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
            }
            .background(fieldBackground)
        }
    }

    private var unlockField: some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldLabel("解锁时间", hint: "到期自动解封")
            HStack(spacing: 7) {
                ForEach(QuickUnlock.allCases) { option in
                    Button {
                        applyQuick(option)
                    } label: {
                        Text(option.label)
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .foregroundStyle(quick == option ? Theme.paper : Theme.ink2)
                            .background(RoundedRectangle(cornerRadius: 10).fill(quick == option ? Theme.ink : Theme.card))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(quick == option ? Color.clear : Theme.line, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            DatePicker("解锁时间", selection: unlockBinding, in: minUnlock..., displayedComponents: [.date, .hourAndMinute])
                .datePickerStyle(.compact)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "zh_Hans_CN"))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(fieldBackground)

            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .font(.system(size: 11, weight: .semibold))
                Text(targetText)
                    .font(.system(size: 11.5))
                    .lineLimit(2)
            }
            .foregroundStyle(Theme.brass)
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.brassSoft))

            Button {
                unlockAt = clock.now().addingTimeInterval(60)
                quick = nil
            } label: {
                Text("想马上看开封效果？试试 60 秒后解锁 ›")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.muted)
            }
            .buttonStyle(.plain)
        }
    }

    private var imageField: some View {
        VStack(alignment: .leading, spacing: 8) {
            fieldLabel("附一张图片", hint: storeManager.isPro ? "选填" : "Pro 功能")
            if let preview {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: preview)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 190)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    Button {
                        imageData = nil
                        self.preview = nil
                        photoItem = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(.black.opacity(0.55)))
                    }
                    .buttonStyle(.plain)
                    .padding(8)
                }
            } else if storeManager.isPro {
                PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                    imagePickLabel
                }
            } else {
                Button {
                    showPaywall = true
                } label: {
                    imagePickLabel
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var imagePickLabel: some View {
        HStack(spacing: 7) {
            Image(systemName: "photo")
                .font(.system(size: 14, weight: .semibold))
            Text("选择图片")
                .font(.system(size: 13.5, weight: .semibold))
            if !storeManager.isPro {
                Text("PRO")
                    .font(Theme.mono(9.5, weight: .bold))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Theme.proGold.opacity(0.2)))
            }
        }
        .foregroundStyle(Theme.ink2)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Theme.card)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
        )
    }

    private var offlineNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 12, weight: .semibold))
            Text("现在连不上时间服务器，先按本机时钟计时；联网后会自动按标准时间校正，火漆只认标准时间。")
                .font(.system(size: 11.5))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Theme.amber)
        .padding(11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 11).fill(Theme.brassSoft))
    }

    private var sealBar: some View {
        VStack(spacing: 8) {
            Button(action: seal) {
                HStack(spacing: 7) {
                    Image(systemName: "seal")
                        .font(.system(size: 15, weight: .semibold))
                    Text("火漆封存")
                }
            }
            .buttonStyle(InkButtonStyle(background: Theme.wax, foreground: Color(hex: "FFF6EE")))

            if !storeManager.isPro {
                Text("免费版可封存 \(CapsuleStore.freeLimit) 颗胶囊 · 已用 \(store.userCapsuleCount) 颗")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(Theme.paper.opacity(0.96))
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.line).frame(height: 1)
        }
    }

    private var fieldBackground: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Theme.card)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
    }

    private func fieldLabel(_ title: String, hint: String?) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 11.5, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(Theme.ink2)
            Spacer(minLength: 8)
            if let hint {
                Text(hint)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: - 时间

    private var targetText: String {
        let now = clock.now()
        let diff = unlockAt.timeIntervalSince(now)
        let dateText = TimeText.long(unlockAt)
        if diff <= 0 { return "解锁于 \(dateText)（已过期，将立即解锁）" }
        let days = Int((diff / 86_400).rounded())
        let extra = days >= 1 ? "（\(days) 天后）" : "（\(max(1, Int((diff / 60).rounded()))) 分钟后）"
        return "解锁于 \(dateText) \(extra)"
    }

    private func applyQuick(_ option: QuickUnlock) {
        quick = option
        let now = clock.now()
        switch option {
        case .month:
            unlockAt = Self.addMonths(1, to: now)
        case .hundredDays:
            unlockAt = now.addingTimeInterval(100 * 86_400)
        case .year:
            unlockAt = Self.addMonths(12, to: now)
        case .custom:
            break
        }
    }

    private static func addMonths(_ months: Int, to date: Date) -> Date {
        var calendar = TimeText.calendar
        calendar.timeZone = TimeZone.current
        return calendar.date(byAdding: .month, value: months, to: date) ?? date.addingTimeInterval(Double(months) * 30 * 86_400)
    }

    // MARK: - 图片

    private func loadPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else { return }
                let compressed = ImageStore.compress(data)
                await MainActor.run {
                    if let compressed {
                        imageData = compressed
                        preview = UIImage(data: compressed)
                    } else {
                        errorMessage = "这张图片读不出来，换一张试试"
                    }
                }
            } catch {
                await MainActor.run { errorMessage = "读取图片失败：\(error.localizedDescription)" }
            }
        }
    }

    // MARK: - 封存

    private func seal() {
        focus = nil
        let now = clock.now()
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedLetter = letter.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            errorMessage = "给这颗胶囊起个标题吧"
            focus = .title
            return
        }
        guard !trimmedLetter.isEmpty else {
            errorMessage = "信里还空着，写点什么再封存"
            focus = .letter
            return
        }
        guard unlockAt.timeIntervalSince(now) >= 5 else {
            errorMessage = "解锁时间要在 5 秒之后"
            return
        }
        guard store.canSealAnother(isPro: storeManager.isPro) else {
            errorMessage = nil
            showPaywall = true
            return
        }

        let finalImage: Data? = storeManager.isPro ? imageData : nil
        guard let capsule = store.seal(title: trimmedTitle,
                                       mood: mood,
                                       body: trimmedLetter,
                                       unlockAt: unlockAt,
                                       sealedAt: now,
                                       imageData: finalImage,
                                       standardTime: clock.isStandard) else {
            errorMessage = store.lastError ?? "封存失败，稍后再试一次"
            return
        }

        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.easeOut(duration: 0.2)) {
            sealResult = SealResult(title: capsule.title, unlockAt: capsule.unlockAt)
        }

        Task {
            if storeManager.isPro, !notifier.isAuthorized {
                await notifier.requestAuthorization()
            }
            await notifier.sync(capsules: store.capsules, enabled: storeManager.isPro, now: clock.now())
            try? await Task.sleep(nanoseconds: 1_350_000_000)
            dismiss()
        }
    }
}

/// 火漆按下去之后的一层封存动画。
struct SealFlashView: View {
    let result: SealResult

    var body: some View {
        ZStack {
            Color(hex: "0A1220").opacity(0.94).ignoresSafeArea()
            VStack(spacing: 14) {
                WaxSeal(size: 110)
                    .scaleEffect(1)
                    .shadow(color: Theme.wax.opacity(0.4), radius: 24)
                Text("已封存")
                    .font(Theme.display(24, weight: .bold))
                    .foregroundStyle(Color(hex: "F1EAD9"))
                Text(result.title)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(Color(hex: "C0B49B"))
                    .lineLimit(1)
                    .padding(.horizontal, 32)
                Text("解锁于 \(TimeText.dateTime(result.unlockAt))")
                    .font(Theme.mono(12))
                    .foregroundStyle(Theme.proGold)
            }
        }
    }
}

struct SealResult: Equatable {
    let title: String
    let unlockAt: Date
}

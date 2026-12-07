// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 huamidev
//
//  WCEggView.swift
//  聊天彩蛋：查看和修改已有彩蛋的关键词、有效期、掉落图片，新建彩蛋，还原官方配置。
//

import ImageIO
import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum EggImage {
    static let maxPixel = 240

    /// 掉落图缩到最长边 240 像素，保留透明。多帧的图（GIF、APNG、动态 WebP）转成 GIF，
    /// 微信用 MMAnimatedImageDecoder 解码，默认配置下走 GIF 解码器，APNG 只会显示第一帧。
    static func render(_ data: Data) -> (data: Data, ext: String)? {
        if let source = CGImageSourceCreateWithData(data as CFData, nil), CGImageSourceGetCount(source) > 1 {
            return renderGIF(source).map { ($0, "gif") }
        }
        return renderPNG(data).map { ($0, "png") }
    }

    private static func renderPNG(_ data: Data) -> Data? {
        guard let image = UIImage(data: data), image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = min(1, CGFloat(maxPixel) / max(image.size.width * image.scale, image.size.height * image.scale))
        let size = CGSize(width: max(1, (image.size.width * image.scale * scale).rounded()),
                          height: max(1, (image.size.height * image.scale * scale).rounded()))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).pngData { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    private static func renderGIF(_ source: CGImageSource) -> Data? {
        let count = CGImageSourceGetCount(source)
        let out = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(out, UTType.gif.identifier as CFString, count, nil) else { return nil }
        CGImageDestinationSetProperties(destination, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                       kCGImageSourceCreateThumbnailWithTransform: true,
                       kCGImageSourceThumbnailMaxPixelSize: maxPixel] as CFDictionary
        for index in 0..<count {
            guard let frame = CGImageSourceCreateThumbnailAtIndex(source, index, options) else { return nil }
            let frameProperties = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay(source, index)]]
            CGImageDestinationAddImage(destination, frame, frameProperties as CFDictionary)
        }
        return CGImageDestinationFinalize(destination) ? out as Data : nil
    }

    /// 每帧时长，GIF / APNG / WebP 各放在自己的字典里。
    private static func delay(_ source: CGImageSource, _ index: Int) -> Double {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any] ?? [:]
        let keys: [(CFString, CFString, CFString)] = [
            (kCGImagePropertyGIFDictionary, kCGImagePropertyGIFUnclampedDelayTime, kCGImagePropertyGIFDelayTime),
            (kCGImagePropertyPNGDictionary, kCGImagePropertyAPNGUnclampedDelayTime, kCGImagePropertyAPNGDelayTime),
            (kCGImagePropertyWebPDictionary, kCGImagePropertyWebPUnclampedDelayTime, kCGImagePropertyWebPDelayTime),
        ]
        for (dictionary, unclamped, clamped) in keys {
            guard let info = properties[dictionary] as? [CFString: Any] else { continue }
            if let value = (info[unclamped] ?? info[clamped]) as? Double, value > 0 { return value }
        }
        return 0.1
    }

    static func newFileName(ext: String) -> String {
        WCEggStore.imagePrefix + UUID().uuidString.prefix(8).lowercased() + "." + ext
    }
}

@MainActor
final class WCEggModel: ObservableObject {
    @Published var items: [EggItem] = []
    @Published var images: [String: Data] = [:]
    @Published var hasBackup = false
    @Published var loaded = false
    @Published var busy = false
    @Published var message: String?

    private var root: EggNode?
    private var nodes: [EggNode] = []
    private let store = WCEggStore()

    func load(container: String?) async {
        guard let container, !container.isEmpty else { items = []; loaded = true; message = "尚未定位微信容器"; return }
        do {
            let snapshot = try await store.load(container: container)
            guard let root = EggXML.parse(snapshot.xml) else { throw CustomizationFailure("egg.xml 格式不认识。") }
            self.root = root
            let entries = EggConfig.items(in: root)
            nodes = entries.map(\.node)
            items = entries.map(\.item)
            images = snapshot.images
            hasBackup = snapshot.hasBackup
        } catch {
            root = nil; nodes = []; items = []
            message = describe(error)
        }
        loaded = true
    }

    /// index 为 nil 表示新建。成功返回 true。
    func save(_ item: EggItem, at index: Int?, container: String, lock: Bool) async -> Bool {
        guard let root else { return false }
        let node: EggNode
        if let index, nodes.indices.contains(index) {
            node = nodes[index]
        } else {
            node = EggConfig.newNode()
            root.children.append(node)
        }
        EggConfig.apply(item, to: node)
        let newImages = Dictionary(item.drops.compactMap { drop in drop.newImage.map { (drop.fileName, $0) } }) { $1 }
        return await write(root, newImages: newImages, container: container, lock: lock, done: "已保存")
    }

    func delete(at index: Int, container: String, lock: Bool) async -> Bool {
        guard let root, nodes.indices.contains(index) else { return false }
        let node = nodes[index]
        root.children.removeAll { $0 === node }
        return await write(root, newImages: [:], container: container, lock: lock, done: "已删除")
    }

    func restore(container: String) async {
        busy = true; defer { busy = false }
        do {
            try await store.restore(container: container)
            message = "已还原官方彩蛋，重启微信后生效。"
        } catch { message = describe(error) }
        await load(container: container)
    }

    func renderPhoto(_ data: Data) -> (data: Data, ext: String)? {
        guard let image = EggImage.render(data) else { message = "这张图片用不了，换一张试试。"; return nil }
        return image
    }

    private func write(_ root: EggNode, newImages: [String: Data], container: String, lock: Bool, done: String) async -> Bool {
        busy = true; defer { busy = false }
        let xml = EggXML.serialize(root)
        var ok = false
        do {
            try await store.save(xml: xml, newImages: newImages, container: container, lock: lock)
            message = "\(done)，重启微信后生效。"
            ok = true
        } catch { message = describe(error) }
        // 失败时也重新读一遍，丢掉内存里改了一半的节点。
        await load(container: container)
        return ok
    }

    private func describe(_ error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }
}

struct WCEggView: View {
    @EnvironmentObject private var store: WCLabStore
    @StateObject private var model = WCEggModel()
    @State private var asksRestore = false

    private var container: String? { store.selectedContainerPath ?? store.containerPath }

    var body: some View {
        List {
            Section {
                ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                    NavigationLink {
                        WCEggEditView(model: model, item: item, index: index, container: container)
                    } label: {
                        EggRow(item: item, images: model.images)
                    }
                }
                if !model.items.isEmpty {
                    NavigationLink {
                        WCEggEditView(model: model, item: .blank(), index: nil, container: container)
                    } label: {
                        Label("新建彩蛋", systemImage: "plus")
                            .foregroundStyle(.tint)
                    }
                }
            } footer: {
                Text("消息里包含关键词就会触发，自己发的和收到的都算。\n只在这台手机上播放，改完重启微信生效。")
            }
            .disabled(model.busy || store.isBusy)

            if model.hasBackup {
                Section {
                    Button("还原官方彩蛋", role: .destructive) { asksRestore = true }
                        .disabled(model.busy || store.isBusy)
                } footer: {
                    Text("写回第一次修改前的官方配置，删掉 WCLab 加的图片。")
                }
            }
        }
        .navigationTitle("聊天彩蛋")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if model.busy || !model.loaded { ProgressView() }
            }
        }
        .task(id: container) { await model.load(container: container) }
        .alert("还原官方彩蛋？", isPresented: $asksRestore) {
            Button("取消", role: .cancel) {}
            Button("还原", role: .destructive) { Task { if let container { await model.restore(container: container) } } }
        }
        .alert("聊天彩蛋", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("好的", role: .cancel) { model.message = nil }
        } message: { Text(model.message ?? "") }
    }
}

private struct EggRow: View {
    let item: EggItem
    let images: [String: Data]

    var body: some View {
        HStack(spacing: 12) {
            EggThumbnail(data: item.drops.first.flatMap { $0.newImage ?? images[$0.fileName] },
                         symbol: item.isMagic ? "sparkles" : "photo")
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(item.displayName)
                    if item.isExpired {
                        Text("已过期").font(.caption).foregroundStyle(.red)
                    } else if item.isMagic {
                        Text("满屏动画").font(.caption).foregroundStyle(.secondary)
                    }
                }
                Text(item.keywords.prefix(4).map(\.text).joined(separator: "、"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }
}

private struct EggThumbnail: View {
    let data: Data?
    var symbol = "photo"
    var size: CGFloat = 36

    var body: some View {
        Group {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                Image(systemName: symbol).foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}

struct WCEggEditView: View {
    @ObservedObject var model: WCEggModel
    @EnvironmentObject private var store: WCLabStore
    @Environment(\.dismiss) private var dismiss
    @State private var draft: EggItem
    @State private var newKeyword = ""
    @FocusState private var focus: KeywordFocus?
    @State private var asksDelete = false
    let index: Int?
    let container: String?

    init(model: WCEggModel, item: EggItem, index: Int?, container: String?) {
        self.model = model
        self.index = index
        self.container = container
        _draft = State(initialValue: item)
    }

    private enum KeywordFocus: Hashable {
        case row(UUID)
        case new
    }

    /// 已有的关键词加上最下面那行还没回车的，去掉空的和重复的。
    private var finalKeywords: [EggKeyword] {
        var seen = Set<String>()
        var list: [EggKeyword] = []
        for keyword in draft.keywords + [EggKeyword(text: newKeyword)] {
            let text = keyword.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, seen.insert(text).inserted else { continue }
            var copy = keyword
            copy.text = text
            list.append(copy)
        }
        return list
    }

    private var canSave: Bool {
        !finalKeywords.isEmpty && (draft.isMagic ? !(draft.magicEffect ?? "").isEmpty : !draft.drops.isEmpty)
    }

    /// 样式对应 +[ImplicitAnimationParameterGenerator presetGeneratorForType:] 的 0–4；旧格式只到 3。
    private var dropFooter: String {
        let styles = ["1 往下飘", "2 往上飘", "3 落下回弹", "4 向上抛", "5 横穿屏幕"].prefix(draft.maxStyle + 1)
        return "数量是一次掉几个，最多 60。\n最小、最大是图案边长，单位是点，每个在两者之间随机，官方用 30–40。\n样式：" + styles.joined(separator: "，") + "。"
    }

    var body: some View {
        Form {
            Section("名称") {
                TextField("比如：生日", text: $draft.name)
            }

            if index == nil {
                Section {
                    Picker("效果", selection: Binding(
                        get: { draft.isMagic },
                        set: { draft.magicEffect = $0 ? "CNY2026" : nil }
                    )) {
                        Text("掉落图片").tag(false)
                        Text("满屏动画").tag(true)
                    }
                    .pickerStyle(.segmented)
                }
            }

            Section {
                ForEach($draft.keywords) { $keyword in
                    HStack {
                        TextField("关键词", text: $keyword.text)
                            .focused($focus, equals: .row(keyword.id))
                            .submitLabel(.next)
                            .onSubmit { focus = .new }
                        if let lang = keyword.lang {
                            Text(lang).font(.caption).foregroundStyle(.tertiary)
                        }
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                }
                .onDelete { draft.keywords.remove(atOffsets: $0) }
                TextField(draft.keywords.isEmpty ? "输入关键词，回车换下一个" : "下一个关键词", text: $newKeyword)
                    .focused($focus, equals: .new)
                    .submitLabel(.next)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit(commitKeyword)
            } header: {
                Text("关键词")
            } footer: {
                Text("消息里包含任意一个就会触发。回车接着输入下一个，左滑删除。")
            }

            Section {
                Toggle("限定日期", isOn: Binding(
                    get: { draft.end != nil || draft.begin != nil },
                    set: { on in
                        draft.datesEdited = true
                        if on {
                            draft.begin = Calendar.current.startOfDay(for: Date())
                            draft.end = Calendar.current.date(byAdding: .year, value: 1, to: draft.begin!)
                        } else {
                            draft.begin = nil
                            draft.end = nil
                        }
                    }
                ))
                if draft.begin != nil || draft.end != nil {
                    DatePicker("开始", selection: dateBinding(\.begin), displayedComponents: .date)
                    DatePicker("结束", selection: dateBinding(\.end), displayedComponents: .date)
                }
            } header: {
                Text("有效期")
            } footer: {
                if draft.activityType >= 2 {
                    Text("这是活动彩蛋，触发后要服务端配合，活动结束后改日期也不一定能用。")
                } else if draft.isExpired {
                    Text("已过期，把结束日期往后改才会再触发。")
                }
            }

            if draft.isMagic {
                Section {
                    TextField("动画 id", text: Binding(get: { draft.magicEffect ?? "" }, set: { draft.magicEffect = $0 }))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("满屏动画")
                } footer: {
                    Text("比如 CNY2026。素材不在手机上时不会播放。")
                }
            } else {
                ForEach($draft.drops) { $drop in
                    Section {
                        HStack(spacing: 12) {
                            EggThumbnail(data: drop.newImage ?? model.images[drop.fileName], size: 48)
                            Text(drop.newImage == nil ? drop.fileName : "新图片")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            ImagePickerButton(onPick: { usePhoto($0, replacing: drop.id) }) { Text("换图") }
                                .buttonStyle(.borderless)
                        }
                        Stepper("数量 \(drop.count)", value: $drop.count, in: 1...EggItem.maxCount)
                        Stepper("最小 \(drop.minSize)", value: $drop.minSize, in: 10...200, step: 5)
                        Stepper("最大 \(drop.maxSize)", value: $drop.maxSize, in: max(10, drop.minSize)...240, step: 5)
                        Picker("样式", selection: $drop.style) {
                            ForEach(0...draft.maxStyle, id: \.self) { Text(String($0 + 1)).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        if draft.isNewFormat && draft.drops.count > 1 {
                            Button("移除这张图", role: .destructive) {
                                draft.drops.removeAll { $0.id == drop.id }
                            }
                        }
                    } header: {
                        Text("掉落")
                    } footer: {
                        Text(dropFooter)
                    }
                }

                if draft.isNewFormat || draft.drops.isEmpty {
                    Section {
                        ImagePickerButton(onPick: { usePhoto($0, replacing: nil) }) {
                            Label("添加图片", systemImage: "photo.badge.plus")
                        }
                    } footer: {
                        Text("用透明背景的方图效果最好，支持 GIF 动图。\n加了几张图时，每次触发随机用其中一张。")
                    }
                }
            }

            if index != nil {
                Section {
                    Button("删除这个彩蛋", role: .destructive) { asksDelete = true }
                }
            }
        }
        .navigationTitle(index == nil ? "新建彩蛋" : draft.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .disabled(model.busy)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("保存") {
                    draft.keywords = finalKeywords
                    newKeyword = ""
                    Task {
                        if let container, await model.save(draft, at: index, container: container, lock: store.lockAfterWrite) {
                            dismiss()
                        }
                    }
                }
                .disabled(!canSave || model.busy)
            }
        }
        .alert("删除这个彩蛋？", isPresented: $asksDelete) {
            Button("取消", role: .cancel) {}
            Button("删除", role: .destructive) {
                Task {
                    if let index, let container, await model.delete(at: index, container: container, lock: store.lockAfterWrite) {
                        dismiss()
                    }
                }
            }
        }
    }

    /// 回车后把这行收进列表，光标留在新的空行继续输入。
    private func commitKeyword() {
        let text = newKeyword.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty, !draft.keywords.contains(where: { $0.text == text }) {
            draft.keywords.append(EggKeyword(text: text))
        }
        newKeyword = ""
        focus = .new
    }

    private func dateBinding(_ keyPath: WritableKeyPath<EggItem, Date?>) -> Binding<Date> {
        Binding(get: { draft[keyPath: keyPath] ?? Date() },
                set: { draft[keyPath: keyPath] = $0; draft.datesEdited = true })
    }

    /// replacing 为 nil 表示新加一张。
    private func usePhoto(_ photo: Data, replacing id: UUID?) {
        guard let image = model.renderPhoto(photo) else { return }
        let name = EggImage.newFileName(ext: image.ext)
        if let id, let i = draft.drops.firstIndex(where: { $0.id == id }) {
            draft.drops[i].newImage = image.data
            draft.drops[i].fileName = name
        } else {
            draft.drops.append(EggDrop(fileName: name, count: 30, newImage: image.data))
        }
    }
}

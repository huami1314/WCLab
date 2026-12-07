// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 huamidev
//
//  WCLaunchView.swift
//  微信启动图：预览当前启动快照、换成自选图片、还原。
//

import SwiftUI
import UIKit

@MainActor
final class WCLaunchModel: ObservableObject {
    @Published var state: LaunchArtworkState?
    @Published var loading = false
    @Published var busy = false
    @Published var message: String?

    private let store = WCLaunchStore()

    func load(container: String?, app: String) async {
        guard let container, !container.isEmpty else { state = nil; message = "尚未定位微信容器"; return }
        loading = true; defer { loading = false }
        do { state = try await store.state(container: container, app: app) }
        catch { message = describe(error); state = nil }
    }

    func apply(photo: Data, container: String, app: String) async {
        busy = true; defer { busy = false }
        do {
            guard photo.count <= LaunchArtworkImages.maximumPhoto else {
                throw CustomizationFailure("This image could not be used. Choose another image.")
            }
            let count = try await store.apply(photo, container: container, app: app)
            message = "已替换 \(count) 张启动图，重启微信后生效。"
            await load(container: container, app: app)
        } catch { message = describe(error) }
    }

    func restore(container: String, app: String) async {
        busy = true; defer { busy = false }
        do {
            let count = try await store.restore(container: container, app: app)
            message = "已还原 \(count) 张启动图，重启微信后生效。"
            await load(container: container, app: app)
        } catch { message = describe(error) }
    }

    private func describe(_ error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }
}

struct WCLaunchView: View {
    @EnvironmentObject private var store: WCLabStore
    @StateObject private var model = WCLaunchModel()
    @State private var picking = false

    private var container: String? { store.selectedContainerPath ?? store.containerPath }
    private var appID: String {
        let bid = store.wechatApps.first { $0.containerPath == container }?.bundleID
        return (bid?.isEmpty == false ? bid! : "com.tencent.xin")
    }

    var body: some View {
        List {
            Section {
                if let data = model.state?.preview, let image = UIImage(data: data) {
                    HStack {
                        Spacer()
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 360)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.quaternary))
                        Spacer()
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Color.clear)
                } else if model.loading {
                    HStack { ProgressView(); Text("读取中…").foregroundStyle(.secondary) }
                } else {
                    EmptyStatePlaceholder("没有启动图",
                                          systemImage: "photo.on.rectangle",
                                          description: Text(container == nil ? "先在「实验室」页定位微信容器。" : "先打开一次微信再退出，让系统生成启动快照，然后重新读取。"))
                }
            } header: {
                Text("当前启动图")
            } footer: {
                if let s = model.state, s.count > 0 {
                    Text("共 \(s.count) 张快照，分辨率 \(s.width)×\(s.height)。")
                }
            }

            if model.state?.count ?? 0 > 0 {
                Section {
                    Button {
                        picking = true
                    } label: { Label("换成自选图片", systemImage: "photo") }
                    .disabled(model.busy)

                    if model.state?.canRestore == true {
                        Button(role: .destructive) {
                            Task { if let c = container { await model.restore(container: c, app: appID) } }
                        } label: { Label("还原原始启动图", systemImage: "arrow.uturn.backward") }
                        .disabled(model.busy)
                    }
                } footer: {
                    Text("图片会按每张快照的分辨率居中裁切填满。替换后需重启微信。")
                }
            }

            if model.busy {
                Section { HStack { ProgressView(); Text("处理中…").foregroundStyle(.secondary) } }
            }
        }
        .navigationTitle("启动图")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: container) { await model.load(container: container, app: appID) }
        .imagePicker(isPresented: $picking) { photo in
            Task { if let c = container { await model.apply(photo: photo, container: c, app: appID) } }
        }
        .alert("启动图", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("好的", role: .cancel) { model.message = nil }
        } message: { Text(model.message ?? "") }
    }

}

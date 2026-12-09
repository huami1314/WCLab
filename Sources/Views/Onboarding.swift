// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 huamidev
//
//  Onboarding.swift
//  安装方式与系统兼容：首次启动的引导页，关于页的「兼容系统」也复用这里的卡片。
//

import SwiftUI

enum VersionInfo {
    /// 巨魔版最低系统。
    static let trollMin = "iOS 16.0"
    /// 侧载 / 自签走 worse_query 的上限。
    static let sideloadMax = "iOS 27.3 beta 1"
    /// 关于页「兼容系统」那一行的概括。
    static let summary = String(localized: "TrollStore 16.0+ · Sideload ≤ 27.3b1")
    /// 当前设备系统版本。
    static var current: String { UIDevice.current.systemVersion }
}

/// 一种安装方式：支持范围用正向一句话，其余作次要说明。
struct InstallRoute: Identifiable {
    let id = UUID()
    let title: String
    let badge: String
    let support: String
    let points: [String]
    let note: String?
}

enum InstallGuide {
    static let routes: [InstallRoute] = [
        InstallRoute(
            title: String(localized: "TrollStore"),
            badge: ".tipa",
            support: String(localized: "iOS 16.0 and later"),
            points: [String(localized: "Works on any iOS version TrollStore can be installed on"), String(localized: "Reads and writes the WeChat container directly")],
            note: String(localized: "It works when the sandbox self-check shows direct: ok.")
        ),
        InstallRoute(
            title: String(localized: "Sideload / Self-Signed"),
            badge: ".ipa",
            support: String(localized: "iOS 27.3 beta 1 and earlier"),
            points: [String(localized: "iOS 26.x needs alt flags")],
            note: String(localized: "worse_query doesn't support later versions yet. The sandbox self-check shows whether access works.")
        ),
    ]
}

/// 一张安装方式卡片：标题 + 包名徽标 + 支持范围 + 几条要点 + 备注。
struct InstallRouteCard: View {
    let route: InstallRoute

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(route.title)
                    .font(.headline)
                Text(route.badge)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.green)
                Text(route.support)
                    .font(.subheadline.weight(.medium))
            }

            if !route.points.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(route.points, id: \.self) { point in
                        Text(point)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if let note = route.note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// 首次启动的引导页：按安装方式说明哪些系统支持、哪些不支持。
struct OnboardingView: View {
    var onContinue: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    ForEach(InstallGuide.routes) { InstallRouteCard(route: $0) }
                    Text("This device: iOS \(VersionInfo.current)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 2)
                }
                .padding(20)
            }

            Button(action: onContinue) {
                Text("Get Started")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                BrandMark(size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Install & Compatibility")
                        .font(.title2.weight(.bold))
                    Text("Check that your iOS version is supported")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.top, 8)
    }
}

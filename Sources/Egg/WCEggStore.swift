// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 huamidev
//
//  WCEggStore.swift
//  聊天彩蛋目录的读写：<微信容器>/Library/WechatPrivate/StoreEmotion/EmojiEggConfig，里面是 egg.xml 和掉落用的图片。
//  这个目录不分账号（+[EmoticonUtil getEmotionCommonCacheDir] 只拼了 GetLibraryCachePath），一个容器一份。
//  第一次修改前把官方的 egg.xml 和目录里原有的文件名单存到 App 的 Documents/EggBackups，
//  还原时写回原版 xml，并删掉名单外、WCLab 加进去的图片。
//

import Foundation

struct EggSnapshot: Sendable {
    let directory: String
    let xml: Data
    let images: [String: Data]
    let hasBackup: Bool
    let locked: Bool
}

actor WCEggStore {
    static let xmlName = "egg.xml"
    static let imagePrefix = "wclab_"

    nonisolated static func eggDirectory(container: String) -> String {
        (container as NSString).appendingPathComponent("Library/WechatPrivate/StoreEmotion/EmojiEggConfig")
    }

    private static var backupRoot: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("EggBackups", isDirectory: true)
    }

    private static func backupDirectory(container: String) -> URL {
        // 多开时每个容器各一份，用容器目录名区分。
        backupRoot.appendingPathComponent((container as NSString).lastPathComponent, isDirectory: true)
    }

    private func withAccess<T>(_ dir: String, _ body: () throws -> T) throws -> T {
        let handle = WCGrantAccess(dir, nil)
        guard handle >= 0 else { throw CustomizationFailure("没能访问彩蛋目录，请先在首页重新读取。") }
        defer { WCReleaseAccess(handle) }
        return try body()
    }

    private func fileNames(in dir: String) throws -> [String] {
        try withAccess(dir) { try FileManager.default.contentsOfDirectory(atPath: dir) }
    }

    private func read(_ path: String) -> Data? {
        WCExptStore.readFile(path, diagnostic: nil)
    }

    private func write(_ data: Data, to path: String) throws {
        var diag: NSString?
        guard WCExptStore.write(data, toPath: path, diagnostic: &diag) else {
            throw CustomizationFailure("写入 \((path as NSString).lastPathComponent) 失败：\((diag as String?) ?? "未知")")
        }
    }

    private static func isLocked(_ path: String) -> Bool {
        var info = stat()
        return lstat(path, &info) == 0 && info.st_flags & UInt32(UF_IMMUTABLE) != 0
    }

    private static func setLocked(_ path: String, _ locked: Bool) {
        var info = stat()
        guard lstat(path, &info) == 0 else { return }
        let flags = locked ? info.st_flags | UInt32(UF_IMMUTABLE) : info.st_flags & ~UInt32(UF_IMMUTABLE)
        if flags != info.st_flags { chflags(path, flags) }
    }

    func load(container: String) throws -> EggSnapshot {
        let dir = Self.eggDirectory(container: container)
        let names = try fileNames(in: dir)
        guard names.contains(Self.xmlName), let xml = read((dir as NSString).appendingPathComponent(Self.xmlName)) else {
            throw CustomizationFailure("还没有彩蛋配置。打开微信进几个聊天，等它下载表情资源后再读取。")
        }
        var images: [String: Data] = [:]
        for name in names where name.lowercased().hasSuffix(".png") {
            if let data = read((dir as NSString).appendingPathComponent(name)), data.count <= 4 * 1024 * 1024 {
                images[name] = data
            }
        }
        let locked = try withAccess(dir) { Self.isLocked((dir as NSString).appendingPathComponent(Self.xmlName)) }
        let backup = Self.backupDirectory(container: container).appendingPathComponent(Self.xmlName)
        return EggSnapshot(directory: dir, xml: xml, images: images,
                           hasBackup: FileManager.default.fileExists(atPath: backup.path), locked: locked)
    }

    /// 写入 egg.xml 和新图片；第一次写之前先备份官方原版。
    func save(xml: Data, newImages: [String: Data], container: String, lock: Bool) throws {
        let dir = Self.eggDirectory(container: container)
        let names = try fileNames(in: dir)
        let xmlPath = (dir as NSString).appendingPathComponent(Self.xmlName)
        guard names.contains(Self.xmlName) else { throw CustomizationFailure("没有找到彩蛋配置。") }
        try backupIfNeeded(container: container, names: names, xmlPath: xmlPath)

        for (name, data) in newImages {
            try write(data, to: (dir as NSString).appendingPathComponent(name))
        }
        try withAccess(dir) { Self.setLocked(xmlPath, false) }
        try write(xml, to: xmlPath)
        if lock { try withAccess(dir) { Self.setLocked(xmlPath, true) } }
    }

    private func backupIfNeeded(container: String, names: [String], xmlPath: String) throws {
        let backup = Self.backupDirectory(container: container)
        let saved = backup.appendingPathComponent(Self.xmlName)
        guard !FileManager.default.fileExists(atPath: saved.path) else { return }
        guard let original = read(xmlPath), EggXML.parse(original) != nil else {
            throw CustomizationFailure("读不了原来的 egg.xml，没有改动。")
        }
        try FileManager.default.createDirectory(at: backup, withIntermediateDirectories: true)
        try original.write(to: saved, options: .atomic)
        let list = try JSONEncoder().encode(names.filter { $0 != Self.xmlName })
        try list.write(to: backup.appendingPathComponent("files.json"), options: .atomic)
    }

    /// 写回官方原版 egg.xml，删掉 WCLab 加的图片，然后删除备份。
    func restore(container: String) throws {
        let dir = Self.eggDirectory(container: container)
        let backup = Self.backupDirectory(container: container)
        guard let original = try? Data(contentsOf: backup.appendingPathComponent(Self.xmlName)) else {
            throw CustomizationFailure("没有找到备份，彩蛋配置可能没被改过。")
        }
        let kept = (try? JSONDecoder().decode([String].self, from: Data(contentsOf: backup.appendingPathComponent("files.json")))) ?? []
        let xmlPath = (dir as NSString).appendingPathComponent(Self.xmlName)
        try withAccess(dir) { Self.setLocked(xmlPath, false) }
        try write(original, to: xmlPath)
        let added = try fileNames(in: dir).filter { $0 != Self.xmlName && !kept.contains($0) && $0.hasPrefix(Self.imagePrefix) }
        try withAccess(dir) {
            for name in added { unlink((dir as NSString).appendingPathComponent(name)) }
        }
        try? FileManager.default.removeItem(at: backup)
    }

    func readPhoto(_ url: URL) throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        guard data.count <= 30 * 1024 * 1024, let png = EggImage.render(data) else {
            throw CustomizationFailure("这张图片用不了，换一张试试。")
        }
        return png
    }
}

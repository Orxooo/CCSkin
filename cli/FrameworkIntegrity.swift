// Copyright (C) 2026 Orxooo
// SPDX-License-Identifier: GPL-3.0-only
import Foundation
import CryptoKit

// Electron 41+ authenticates the Info.plist ASAR table inside its Mach-O image.
// Keep the enabled/version bytes intact and replace only the expected digest.
// Format: electron/electron shell/common/asar/integrity_digest.mm.
enum FrameworkIntegrity {
    static let sentinel = Data("AGbevlPCksUGKNL8TSn7wGmJEuJsXb2A".utf8)

    static func signingIdentity(_ configured: String?) throws -> String {
        if let configured {
            try require(configured != "-","A certificate identity is required to preserve Electron Helper library validation")
            return configured
        }
        let result = try checked("/usr/bin/security",["find-identity","-v","-p","codesigning"])
        let text = String(decoding:result.output,as:UTF8.self)
        let regex = try NSRegularExpression(pattern:#"\b([0-9A-Fa-f]{40}) \"(?:Apple Development|Developer ID Application):[^\n]+"#)
        let identities = regex.matches(in:text,range:NSRange(text.startIndex...,in:text)).map {
            (text as NSString).substring(with:$0.range(at:1))
        }
        try require(identities.count == 1,"Set CLAUDEFONT_TARGET_SIGN_IDENTITY to an Apple signing certificate for this Electron version")
        return identities[0]
    }

    static func signDependencies(_ app: URL, identity: String) throws {
        let framework = app.appendingPathComponent("Contents/Frameworks/Electron Framework.framework")
        let libraries = framework.appendingPathComponent("Versions/A/Libraries")
        let args = ["--force","--sign",identity,"--preserve-metadata=identifier,entitlements,flags"]
        if exists(libraries) {
            try noSymlink(libraries)
            for library in try FileManager.default.contentsOfDirectory(at:libraries,includingPropertiesForKeys:nil).sorted(by:{$0.path < $1.path}) where library.pathExtension == "dylib" {
                try noSymlink(library)
                _ = try checked("/usr/bin/codesign",args + [library.path])
            }
        }
        // Electron links these sibling frameworks; Squirrel itself links the
        // first two. Sign the dependency closure before its loaders.
        for name in ["Mantle", "ReactiveObjC", "Squirrel"] {
            let dependency = app.appendingPathComponent("Contents/Frameworks/" + name + ".framework")
            guard exists(dependency) else { continue }
            try noSymlink(dependency)
            _ = try checked("/usr/bin/codesign",args + [dependency.path])
        }
        _ = try checked("/usr/bin/codesign",args + [framework.path])
        // These Electron loaders must share the framework's Team ID. Retain all
        // existing entitlements; do not disable Helper library validation.
        for name in ["Claude Helper", "Claude Helper (GPU)", "Claude Helper (Renderer)", "Claude Helper (Plugin)"] {
            let helper = app.appendingPathComponent("Contents/Frameworks/" + name + ".app")
            guard exists(helper) else { continue }
            try noSymlink(helper)
            _ = try checked("/usr/bin/codesign",args + [helper.path])
        }
    }

    static func tableDigest(_ info: [String:Any]) throws -> Data {
        guard let table = info["ElectronAsarIntegrity"] as? [String:[String:Any]] else {
            throw EngineError("Electron archive integrity table is missing")
        }
        var bytes = Data()
        for path in table.keys.sorted(by: { $0.compare($1,options:.literal) == .orderedAscending }) {
            guard let algorithm = table[path]?["algorithm"] as? String,
                  let hash = table[path]?["hash"] as? String,
                  algorithm == "SHA256", hash.range(of:"^[0-9a-f]{64}$",options:.regularExpression) != nil else {
                throw EngineError("Unsupported Electron archive integrity entry")
            }
            for value in [path,algorithm,hash] { bytes.append(Data(value.utf8)) }
        }
        return Data(SHA256.hash(data:bytes))
    }

    static func digestRanges(_ bytes: Data) throws -> [Range<Int>] {
        let wholeFile = 0..<bytes.count
        guard bytes.starts(with:[0xca,0xfe,0xba,0xbe]) else {
            return try digestRange(bytes,slice:wholeFile).map { [$0] } ?? []
        }
        func fatField(_ offset: Int) -> Int {
            bytes[offset..<offset+4].reduce(0) { ($0 << 8) | Int($1) }
        }
        try require(bytes.count >= 8,"Truncated universal Electron framework")
        let count = fatField(4)
        try require(count > 0 && count <= (bytes.count-8)/20,"Invalid universal Electron architecture table")
        let tableEnd = 8 + count*20
        let slices = try (0..<count).map { index -> Range<Int> in
            let entry = 8 + index*20
            let offset = fatField(entry+8), size = fatField(entry+12)
            try require(offset >= tableEnd && offset <= bytes.count && size <= bytes.count-offset,
                        "Invalid universal Electron slice")
            return offset..<offset+size
        }.sorted { $0.lowerBound < $1.lowerBound }
        try require(zip(slices,slices.dropFirst()).allSatisfy { $0.upperBound <= $1.lowerBound },
                    "Overlapping universal Electron slices")
        return try slices.compactMap { try digestRange(bytes,slice:$0) }
    }

    private static func digestRange(_ bytes: Data, slice: Range<Int>) throws -> Range<Int>? {
        func number(_ start: Int, _ size: Int = 4) throws -> UInt64 {
            try require(start >= slice.lowerBound && start <= slice.upperBound-size,"Truncated Electron Mach-O slice")
            return (0..<size).reduce(UInt64(0)) { $0 | UInt64(bytes[start+$1]) << (8*$1) }
        }
        func name(_ start: Int) -> String {
            String(decoding:bytes[start..<start+16].prefix(while:{$0 != 0}),as:UTF8.self)
        }
        let base = slice.lowerBound
        let cpu = try number(base+4)
        try require(try number(base) == 0xfeedfacf && (cpu == 0x0100000c || cpu == 0x01000007),
                    "Electron framework requires an arm64 or x86_64 Mach-O slice")
        let count = Int(try number(base+16)), end = base + 32 + Int(try number(base+20))
        try require(end <= slice.upperBound && count <= 4096,"Invalid Electron load commands")
        var cursor = base + 32
        var slot: Range<Int>?
        for _ in 0..<count {
            try require(cursor <= end-8,"Invalid Electron load command header")
            let command = try number(cursor), size = Int(try number(cursor+4))
            try require(size >= 8 && cursor + size <= end,"Invalid Electron load command")
            if command == 0x19 {
                try require(size >= 72,"Truncated Electron segment")
                let sections = Int(try number(cursor+64))
                try require(sections <= (size-72)/80,"Invalid Electron sections")
                for index in 0..<sections {
                    let section = cursor + 72 + index*80
                    if name(section) == "__asar_integrity" && name(section+16) == "__DATA_CONST" {
                        let length = try number(section+40,8), offset = base + Int(try number(section+48))
                        try require(length == 66 && offset <= slice.upperBound-66,
                                    "Unsupported Electron integrity slot")
                        try require(bytes[offset..<offset+32].elementsEqual(sentinel),
                                    "Electron integrity sentinel does not match")
                        if bytes[offset+32] == 0 { continue }
                        try require(bytes[offset+32] == 1 && bytes[offset+33] == 1,
                                    "Unsupported Electron integrity digest version")
                        try require(slot == nil,"Ambiguous Electron integrity slot")
                        slot = offset+34..<offset+66
                    }
                }
            }
            cursor += size
        }
        try require(cursor == end,"Invalid Electron load commands length")
        return slot
    }

    static func binary(_ app: URL) throws -> URL? {
        let framework = app.appendingPathComponent("Contents/Frameworks/Electron Framework.framework")
        let link = framework.appendingPathComponent("Electron Framework")
        guard exists(link) else { return nil }
        let file = link.resolvingSymlinksInPath()
        try require(file.path.hasPrefix(framework.standardizedFileURL.path + "/"),
                    "Electron framework resolves outside its bundle")
        try noSymlink(file)
        return file
    }

    static func update(_ app: URL, from old: [String:Any], to new: [String:Any]) throws -> Bool {
        guard let file = try binary(app) else { return false }
        var bytes = try Data(contentsOf:file)
        let ranges = try digestRanges(bytes)
        guard !ranges.isEmpty else { return false }
        let original = try tableDigest(old)
        try require(ranges.allSatisfy { bytes[$0].elementsEqual(original) },
                    "Electron framework integrity digest does not match the original table")
        let next = try tableDigest(new)
        guard original != next else { return false }
        for range in ranges { bytes.replaceSubrange(range,with:next) }
        let attributes = try FileManager.default.attributesOfItem(atPath:file.path)
        try bytes.write(to:file,options:.atomic)
        if let mode = attributes[.posixPermissions] {
            try FileManager.default.setAttributes([.posixPermissions:mode],ofItemAtPath:file.path)
        }
        return true
    }
}

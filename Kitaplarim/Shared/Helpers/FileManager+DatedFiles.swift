//
//  FileManager+DatedFiles.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 22.11.2026.
//

import Foundation

extension FileManager {
    /// Lists non-hidden files in `directory` whose extension is in `extensions`, reading each modification date once and sorting by it.
    nonisolated func files(
        in directory: URL,
        extensions: Set<String>,
        newestFirst: Bool = true
    ) -> [(url: URL, modified: Date)] {
        let urls = (try? contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: .skipsHiddenFiles
        )) ?? []
        let dated = urls
            .filter { extensions.contains($0.pathExtension) }
            .map { url in
                (url: url, modified: (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast)
            }
        return dated.sorted { newestFirst ? $0.modified > $1.modified : $0.modified < $1.modified }
    }
}

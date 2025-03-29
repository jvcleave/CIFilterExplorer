import Foundation


final class BookmarkManager
{
    // MARK: - Singleton Instance
    
    private static let bookmarkKey = "ScopedBookmarks" // Key for UserDefaults storage
    private static let lastUsedURLKey = "LastUsedVideoURL"

    public static func saveBookmark(for url: URL) {
        do {
            let bookmarkData = try url.bookmarkData(options: .withSecurityScope, includingResourceValuesForKeys: nil, relativeTo: nil)
            var existingBookmarks = loadBookmarks()
            existingBookmarks[url.absoluteString] = bookmarkData
            UserDefaults.standard.set(existingBookmarks, forKey: bookmarkKey)
            UserDefaults.standard.set(url.absoluteString, forKey: lastUsedURLKey)
        } catch {
            print("Failed to create bookmark for \(url): \(error.localizedDescription)")
        }
    }

    
    public static func loadBookmarks() -> [String: Data]
    {
        UserDefaults.standard.dictionary(forKey: bookmarkKey) as? [String: Data] ?? [:]
    }

    public static func restoreScopedBookmarks() -> [URL]
    {
        let bookmarks = loadBookmarks()
        var validURLs: [URL] = []
        
        for (urlString, bookmarkData) in bookmarks
        {
            do
            {
                var isStale = false
                let resolvedURL = try URL(resolvingBookmarkData: bookmarkData, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &isStale)
                
                if isStale
                {
                    print("Stale bookmark for \(urlString)")
                    continue
                }
                
                if resolvedURL.startAccessingSecurityScopedResource()
                {
                    print("Successfully started accessing \(resolvedURL)")
                    validURLs.append(resolvedURL) // Store valid URLs
                }
                else
                {
                    print("Failed to start security scope for \(urlString)")
                }
            }
            catch
            {
                print("Failed to resolve bookmark for \(urlString): \(error.localizedDescription)")
            }
        }
        return validURLs
    }

    
    public static func removeBookmark(for url: URL)
    {
        var existingBookmarks = loadBookmarks()
        if let removedBookmark = existingBookmarks.removeValue(forKey: url.absoluteString)
        {
            print("Removed bookmark for \(url): \(removedBookmark)")
        }
        else
        {
            print("No bookmark found for \(url)")
        }
        UserDefaults.standard.set(existingBookmarks, forKey: bookmarkKey)
    }
    
    public static func getLastUsedVideoURL() -> URL? {
        guard let urlString = UserDefaults.standard.string(forKey: lastUsedURLKey),
              let bookmarkData = loadBookmarks()[urlString] else {
            return nil
        }
        
        do {
            var isStale = false
            let resolvedURL = try URL(resolvingBookmarkData: bookmarkData, options: .withSecurityScope, relativeTo: nil, bookmarkDataIsStale: &isStale)
            
            if isStale {
                print("Stale bookmark for last-used video.")
                return nil
            }
            
            if resolvedURL.startAccessingSecurityScopedResource() {
                print("Restored last-used video: \(resolvedURL.lastPathComponent)")
                return resolvedURL
            } else {
                print("Failed to start security scope for last-used video.")
                return nil
            }
            
        } catch {
            print("Error resolving last-used video bookmark: \(error)")
            return nil
        }
    }

}

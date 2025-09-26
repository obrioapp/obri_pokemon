//
//  ImageCache.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//
import UIKit
import Foundation

final class ImageCache: ImageCacheProtocol {
    private let cache = NSCache<NSString, UIImage>()
    private let urlSession: URLSession
    private let maxCacheSize = 20
    private var cacheOrder: [String] = []
    private let queue = DispatchQueue(label: "ImageCache", attributes: .concurrent)
    
    init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
        cache.countLimit = maxCacheSize
    }
    
    func getImage(for url: String) -> UIImage? {
        return queue.sync {
            return cache.object(forKey: NSString(string: url))
        }
    }
    
    func setImage(_ image: UIImage, for url: String) {
        queue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            self.cacheOrder.removeAll { $0 == url }
            self.cacheOrder.insert(url, at: 0)
            
            if self.cacheOrder.count > self.maxCacheSize {
                let urlsToRemove = Array(self.cacheOrder.suffix(from: self.maxCacheSize))
                self.cacheOrder.removeLast(urlsToRemove.count)
                
                for urlToRemove in urlsToRemove {
                    self.cache.removeObject(forKey: NSString(string: urlToRemove))
                }
            }
            
            self.cache.setObject(image, forKey: NSString(string: url))
        }
    }
    
    func downloadImage(from urlString: String) async throws -> UIImage {
        if let cachedImage = getImage(for: urlString) {
            return cachedImage
        }
        
        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }
        
        let (data, response) = try await urlSession.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
        
        guard let image = UIImage(data: data) else {
            throw URLError(.cannotDecodeContentData)
        }
        
        setImage(image, for: urlString)
        return image
    }
}

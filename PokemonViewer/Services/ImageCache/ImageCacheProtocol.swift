//
//  ImageCacheProtocol.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import UIKit
import Foundation

protocol ImageCacheProtocol {
    func getImage(for url: String) -> UIImage?
    func setImage(_ image: UIImage, for url: String)
    func downloadImage(from urlString: String) async throws -> UIImage
}

//
//  PokemonDetailViewModel.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import Foundation
import UIKit

final class PokemonDetailViewModel: PokemonDetailViewModelProtocol {
    let pokemon: Pokemon
    private let favoritesManager: FavoritesManagerProtocol
    private let imageCache: ImageCacheProtocol
    
    var isFavorite: Bool {
        return favoritesManager.isFavorite(pokemon)
    }
    
    var favoriteStatusDidChange: ((Bool) -> Void)?
    
    init(pokemon: Pokemon, favoritesManager: FavoritesManagerProtocol, imageCache: ImageCacheProtocol) {
        self.pokemon = pokemon
        self.favoritesManager = favoritesManager
        self.imageCache = imageCache
    }
    
    func toggleFavorite() {
        favoritesManager.toggleFavoriteAtomicWithCallback(pokemon) { [weak self] newStatus in
            DispatchQueue.main.async {
                self?.favoriteStatusDidChange?(newStatus)
            }
        }
    }
    
    func loadImage() async throws -> UIImage {
        return try await imageCache.downloadImage(from: pokemon.imageURLString)
    }
}

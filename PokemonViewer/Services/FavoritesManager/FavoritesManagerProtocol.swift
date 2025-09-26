//
//  FavoritesManagerProtocol.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import Foundation

protocol FavoritesManagerProtocol {
    var favoritesCount: Int { get }
    var favoritesCountDidChange: ((Int) -> Void)? { get set }
    
    func isFavorite(_ pokemon: Pokemon) -> Bool
    func addToFavorites(_ pokemon: Pokemon)
    func removeFromFavorites(_ pokemon: Pokemon)
    func getFavorites() -> [Pokemon]
    
    func toggleFavoriteAtomic(_ pokemon: Pokemon)
    func toggleFavoriteAtomicWithCallback(_ pokemon: Pokemon, completion: @escaping (Bool) -> Void)
}

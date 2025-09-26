//
//  FavoritesManager.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import Foundation

final class FavoritesManager: FavoritesManagerProtocol {
    private var favorites: Set<Int> = []
    private var favoritePokemons: [Int: Pokemon] = [:]
    private let queue = DispatchQueue(label: "FavoritesManager", attributes: .concurrent)
    
    var favoritesCount: Int {
        return queue.sync { favorites.count }
    }
    
    var favoritesCountDidChange: ((Int) -> Void)?
    
    func isFavorite(_ pokemon: Pokemon) -> Bool {
        return queue.sync { favorites.contains(pokemon.id) }
    }
    
    func addToFavorites(_ pokemon: Pokemon) {
        queue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            if !self.favorites.contains(pokemon.id) {
                self.favorites.insert(pokemon.id)
                self.favoritePokemons[pokemon.id] = pokemon
                
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.favoritesCountDidChange?(self.favorites.count)
                }
            }
        }
    }
    
    func removeFromFavorites(_ pokemon: Pokemon) {
        queue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            if self.favorites.contains(pokemon.id) {
                self.favorites.remove(pokemon.id)
                self.favoritePokemons.removeValue(forKey: pokemon.id)
                
                DispatchQueue.main.async { [weak self] in
                    guard let self = self else { return }
                    self.favoritesCountDidChange?(self.favorites.count)
                }
            }
        }
    }
    
    func getFavorites() -> [Pokemon] {
        return queue.sync {
            return favoritePokemons.values.sorted { $0.id < $1.id }
        }
    }

    func toggleFavoriteAtomic(_ pokemon: Pokemon) {
        queue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            let wasFavorite = self.favorites.contains(pokemon.id)
            let newCount: Int
            
            if wasFavorite {
                self.favorites.remove(pokemon.id)
                self.favoritePokemons.removeValue(forKey: pokemon.id)
            } else {
                self.favorites.insert(pokemon.id)
                self.favoritePokemons[pokemon.id] = pokemon
            }
            
            newCount = self.favorites.count
            
            DispatchQueue.main.async { [weak self] in
                self?.favoritesCountDidChange?(newCount)
            }
        }
    }
    
    func toggleFavoriteAtomicWithCallback(_ pokemon: Pokemon, completion: @escaping (Bool) -> Void) {
        queue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            
            let wasFavorite = self.favorites.contains(pokemon.id)
            let newStatus: Bool
            let newCount: Int
            
            if wasFavorite {
                self.favorites.remove(pokemon.id)
                self.favoritePokemons.removeValue(forKey: pokemon.id)
                newStatus = false
            } else {
                self.favorites.insert(pokemon.id)
                self.favoritePokemons[pokemon.id] = pokemon
                newStatus = true
            }
            
            newCount = self.favorites.count
            
            completion(newStatus)
            
            DispatchQueue.main.async { [weak self] in
                self?.favoritesCountDidChange?(newCount)
            }
        }
    }
}

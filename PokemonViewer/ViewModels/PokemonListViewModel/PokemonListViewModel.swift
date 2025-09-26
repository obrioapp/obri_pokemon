//
//  PokemonListViewModel.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import Foundation
import UIKit

final class PokemonListViewModel: PokemonListViewModelProtocol {
    private let pokemonsService: PokemonsService
    private var favoritesManager: FavoritesManagerProtocol
    private let imageCache: ImageCacheProtocol
    
    private var allPokemons: [Pokemon] = []
    private var currentOffset = 0
    private let pageSize = 20
    private var isCurrentlyLoading = false
    
    var pokemons: [Pokemon] {
        return allPokemons
    }
    
    var isLoading: Bool {
        return isCurrentlyLoading
    }
    
    var favoritesCount: Int {
        return favoritesManager.favoritesCount
    }
    
    var pokemonsDidChange: (() -> Void)?
    var loadingDidChange: ((Bool) -> Void)?
    var favoritesCountDidChange: ((Int) -> Void)?
    var errorDidOccur: ((Error) -> Void)?
    
    private var loadingTask: Task<Void, Never>?
    private var paginationTask: Task<Void, Never>?
    private let viewModelQueue = DispatchQueue(label: "PokemonListViewModel", attributes: .concurrent)
    
    init(
        pokemonsService: PokemonsService = PokemonsServiceImpl(),
        favoritesManager: FavoritesManagerProtocol = FavoritesManager(),
        imageCache: ImageCacheProtocol = ImageCache()
    ) {
        self.pokemonsService = pokemonsService
        self.favoritesManager = favoritesManager
        self.imageCache = imageCache
        
        self.favoritesManager.favoritesCountDidChange = { [weak self] count in
            self?.favoritesCountDidChange?(count)
        }
    }
    
    func loadPokemons() {
        loadingTask?.cancel()
        paginationTask?.cancel()
        
        guard !isCurrentlyLoading else { return }
        
        currentOffset = 0
        setLoading(true)
        
        loadingTask = Task { [weak self] in
            guard let self = self else { return }
            
            do {
                let pokemons = try await self.pokemonsService.fetchPokemons(offset: 0, limit: self.pageSize)
                
                guard !Task.isCancelled else { return }
                
                await MainActor.run { [weak self] in
                    guard let self = self else { return }
                    self.allPokemons = pokemons
                    self.currentOffset = self.pageSize
                    self.setLoading(false)
                    self.pokemonsDidChange?()
                }
            } catch {
                guard !Task.isCancelled else { return }
                
                await MainActor.run { [weak self] in
                    guard let self = self else { return }
                    self.setLoading(false)
                    self.errorDidOccur?(error)
                }
            }
        }
    }
    
    func loadMorePokemons() {
        paginationTask?.cancel()
        
        guard !isCurrentlyLoading else { return }
        
        setLoading(true)
        
        paginationTask = Task { [weak self] in
            guard let self = self else { return }
            
            do {
                let pokemons = try await self.pokemonsService.fetchPokemons(
                    offset: self.currentOffset,
                    limit: self.pageSize
                )
                
                guard !Task.isCancelled else { return }
                
                await MainActor.run { [weak self] in
                    guard let self = self else { return }
                    self.allPokemons.append(contentsOf: pokemons)
                    self.currentOffset += self.pageSize
                    self.setLoading(false)
                    self.pokemonsDidChange?()
                }
            } catch {
                guard !Task.isCancelled else { return }
                
                await MainActor.run { [weak self] in
                    guard let self = self else { return }
                    self.setLoading(false)
                    self.errorDidOccur?(error)
                }
            }
        }
    }
    
    func isFavorite(_ pokemon: Pokemon) -> Bool {
        return favoritesManager.isFavorite(pokemon)
    }
    
    func toggleFavorite(_ pokemon: Pokemon) {
        guard let favManager = favoritesManager as? FavoritesManager else {
            return
        }
        favManager.toggleFavoriteAtomic(pokemon)
    }
    
    func deletePokemon(at index: Int) {
        viewModelQueue.async(flags: .barrier) { [weak self] in
            guard let self = self else { return }
            guard index < self.allPokemons.count else { return }
            
            let pokemon = self.allPokemons[index]
            
            if self.favoritesManager.isFavorite(pokemon) {
                self.favoritesManager.removeFromFavorites(pokemon)
            }
            
            self.allPokemons.remove(at: index)
            
            DispatchQueue.main.async { [weak self] in
                self?.pokemonsDidChange?()
            }
        }
    }
    
    func pokemon(at index: Int) -> Pokemon {
        return allPokemons[index]
    }
    
    func numberOfPokemons() -> Int {
        return allPokemons.count
    }
    
    func createDetailViewModel(for pokemon: Pokemon) -> PokemonDetailViewModelProtocol {
        return PokemonDetailViewModel(pokemon: pokemon, favoritesManager: favoritesManager, imageCache: imageCache)
    }
    
    private func setLoading(_ loading: Bool) {
        isCurrentlyLoading = loading
        loadingDidChange?(loading)
    }
    
    deinit {
        loadingTask?.cancel()
        paginationTask?.cancel()
    }
}

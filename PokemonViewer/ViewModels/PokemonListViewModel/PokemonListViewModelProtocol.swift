//
//  PokemonListViewModelProtocol.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//


import Foundation
import UIKit

protocol PokemonListViewModelProtocol {
    var pokemons: [Pokemon] { get }
    var isLoading: Bool { get }
    var favoritesCount: Int { get }
    
    var pokemonsDidChange: (() -> Void)? { get set }
    var loadingDidChange: ((Bool) -> Void)? { get set }
    var favoritesCountDidChange: ((Int) -> Void)? { get set }
    var errorDidOccur: ((Error) -> Void)? { get set }
    
    func loadPokemons()
    func loadMorePokemons()
    func toggleFavorite(_ pokemon: Pokemon)
    func deletePokemon(at index: Int)
    func pokemon(at index: Int) -> Pokemon
    func numberOfPokemons() -> Int
    func isFavorite(_ pokemon: Pokemon) -> Bool
    func createDetailViewModel(for pokemon: Pokemon) -> PokemonDetailViewModelProtocol
}

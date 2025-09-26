//
//  PokemonDetailViewModelProtocol.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import Foundation
import UIKit

protocol PokemonDetailViewModelProtocol {
    var pokemon: Pokemon { get }
    var isFavorite: Bool { get }
    var favoriteStatusDidChange: ((Bool) -> Void)? { get set }
    
    func toggleFavorite()
    func loadImage() async throws -> UIImage
}

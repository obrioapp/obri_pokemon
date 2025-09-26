//
//  PokemonTableViewCell.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import UIKit

protocol PokemonTableViewCellDelegate: AnyObject {
    func pokemonCellDidTapFavorite(_ cell: PokemonTableViewCell, pokemon: Pokemon)
    func pokemonCellDidTapDelete(_ cell: PokemonTableViewCell, pokemon: Pokemon)
    func pokemonCellDidFailToLoadImage(_ cell: PokemonTableViewCell, error: Error)
}

final class PokemonTableViewCell: UITableViewCell {
    static let identifier = "PokemonTableViewCell"
    
    weak var delegate: PokemonTableViewCellDelegate?
    
    private var pokemon: Pokemon?
    private var imageCache: ImageCacheProtocol?
    private var imageLoadTask: Task<Void, Never>?
    
    private let pokemonImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = .systemGray6
        imageView.layer.cornerRadius = 8
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    
    private let activityIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        return indicator
    }()
    
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 18, weight: .semibold)
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let idLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .medium)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let favoriteButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "heart"), for: .normal)
        button.setImage(UIImage(systemName: "heart.fill"), for: .selected)
        button.tintColor = .systemRed
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    private let deleteButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "trash"), for: .normal)
        button.tintColor = .systemRed
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
        setupActions()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        pokemonImageView.image = nil
        activityIndicator.stopAnimating()
        pokemon = nil
        imageLoadTask?.cancel()
        imageLoadTask = nil
    }
    
    private func setupUI() {
        contentView.addSubview(pokemonImageView)
        contentView.addSubview(activityIndicator)
        contentView.addSubview(nameLabel)
        contentView.addSubview(idLabel)
        contentView.addSubview(favoriteButton)
        contentView.addSubview(deleteButton)
        
        NSLayoutConstraint.activate([
            pokemonImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            pokemonImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            pokemonImageView.widthAnchor.constraint(equalToConstant: 60),
            pokemonImageView.heightAnchor.constraint(equalToConstant: 60),
            
            activityIndicator.centerXAnchor.constraint(equalTo: pokemonImageView.centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: pokemonImageView.centerYAnchor),
            
            nameLabel.leadingAnchor.constraint(equalTo: pokemonImageView.trailingAnchor, constant: 16),
            nameLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 16),
            nameLabel.trailingAnchor.constraint(lessThanOrEqualTo: favoriteButton.leadingAnchor, constant: -8),

            idLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            idLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
            idLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -16),
            idLabel.trailingAnchor.constraint(lessThanOrEqualTo: favoriteButton.leadingAnchor, constant: -8),
            
            deleteButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            deleteButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            deleteButton.widthAnchor.constraint(equalToConstant: 44),
            deleteButton.heightAnchor.constraint(equalToConstant: 44),
            
            favoriteButton.trailingAnchor.constraint(equalTo: deleteButton.leadingAnchor, constant: -8),
            favoriteButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            favoriteButton.widthAnchor.constraint(equalToConstant: 44),
            favoriteButton.heightAnchor.constraint(equalToConstant: 44),
        ])
    }
    
    private func setupActions() {
        favoriteButton.addTarget(self, action: #selector(favoriteButtonTapped), for: .touchUpInside)
        deleteButton.addTarget(self, action: #selector(deleteButtonTapped), for: .touchUpInside)
    }
    
    @objc private func favoriteButtonTapped() {
        guard let pokemon = pokemon else { return }
        delegate?.pokemonCellDidTapFavorite(self, pokemon: pokemon)
    }
    
    @objc private func deleteButtonTapped() {
        guard let pokemon = pokemon else { return }
        delegate?.pokemonCellDidTapDelete(self, pokemon: pokemon)
    }
    
    func configure(with pokemon: Pokemon, isFavorite: Bool, imageCache: ImageCacheProtocol) {
        self.pokemon = pokemon
        self.imageCache = imageCache
        
        nameLabel.text = pokemon.name.capitalized
        idLabel.text = "#\(pokemon.id)"
        favoriteButton.isSelected = isFavorite
        
        loadImage(from: pokemon.imageURLString)
    }
    
    private func loadImage(from urlString: String) {
        imageLoadTask?.cancel()
        
        if let cachedImage = imageCache?.getImage(for: urlString) {
            pokemonImageView.image = cachedImage
            return
        }
        
        activityIndicator.startAnimating()
        pokemonImageView.image = nil
        
        imageLoadTask = Task {
            do {
                let image = try await imageCache?.downloadImage(from: urlString)
                
                guard !Task.isCancelled else { return }
                
                await MainActor.run {
                    self.activityIndicator.stopAnimating()
                    self.pokemonImageView.image = image
                }
            } catch {
                guard !Task.isCancelled else { return }
                
                await MainActor.run {
                    self.activityIndicator.stopAnimating()
                    self.pokemonImageView.image = UIImage(systemName: "photo")
                    self.delegate?.pokemonCellDidFailToLoadImage(self, error: error)
                }
            }
        }
    }
}

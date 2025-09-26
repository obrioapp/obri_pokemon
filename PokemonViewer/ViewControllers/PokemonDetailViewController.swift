//
//  PokemonDetailViewController.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import UIKit

final class PokemonDetailViewController: UIViewController {
    private var viewModel: PokemonDetailViewModelProtocol
    private var imageLoadTask: Task<Void, Never>?
    
    private lazy var scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        return scrollView
    }()
    
    private lazy var contentView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()
    
    private lazy var pokemonImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = .systemGray6
        imageView.layer.cornerRadius = 16
        imageView.clipsToBounds = true
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()
    
    private lazy var imageLoadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        return indicator
    }()
    
    private lazy var nameLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 32, weight: .bold)
        label.textColor = .label
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var idLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 18, weight: .medium)
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private lazy var statsStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        stackView.translatesAutoresizingMaskIntoConstraints = false
        return stackView
    }()
    
    private lazy var heightStatView = createStatView(title: "Height", value: "")
    private lazy var weightStatView = createStatView(title: "Weight", value: "")
    
    private lazy var favoriteButton: UIButton = {
        let button = UIButton(type: .custom)
        button.setTitle("Add to Favorites", for: .normal)
        button.setTitle("Remove from Favorites", for: .selected)
        
        let heartImage = UIImage(systemName: "heart")?.withTintColor(.systemRed, renderingMode: .alwaysOriginal)
        let heartFillImage = UIImage(systemName: "heart.fill")?.withTintColor(.systemRed, renderingMode: .alwaysOriginal)
        button.setImage(heartImage, for: .normal)
        button.setImage(heartFillImage, for: .selected)
        
        button.setTitleColor(.label, for: .normal)
        button.setTitleColor(.label, for: .selected)
        button.setTitleColor(.label, for: .highlighted)
        
        button.setBackgroundImage(UIImage.from(color: .systemGray6), for: .normal)
        button.setBackgroundImage(UIImage.from(color: .systemGray6), for: .selected)
        button.setBackgroundImage(UIImage.from(color: .systemGray6), for: .highlighted)
        
        button.layer.cornerRadius = 12
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        button.translatesAutoresizingMaskIntoConstraints = false
        
        return button
    }()
    
    init(viewModel: PokemonDetailViewModelProtocol) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupBindings()
        configurePokemonData()
        loadImage()
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        imageLoadTask?.cancel()
    }
    
    deinit {
        imageLoadTask?.cancel()
        viewModel.favoriteStatusDidChange = nil
    }
    
    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = viewModel.pokemon.name.capitalized
        
        navigationItem.largeTitleDisplayMode = .never
        
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        contentView.addSubview(pokemonImageView)
        contentView.addSubview(imageLoadingIndicator)
        contentView.addSubview(nameLabel)
        contentView.addSubview(idLabel)
        contentView.addSubview(statsStackView)
        contentView.addSubview(favoriteButton)
        
        statsStackView.addArrangedSubview(heightStatView)
        statsStackView.addArrangedSubview(weightStatView)
        
        setupConstraints()
        setupActions()
    }
    
    private func setupConstraints() {
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            contentView.topAnchor.constraint(equalTo: scrollView.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            contentView.widthAnchor.constraint(equalTo: scrollView.widthAnchor),
            
            pokemonImageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 32),
            pokemonImageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            pokemonImageView.widthAnchor.constraint(equalToConstant: 200),
            pokemonImageView.heightAnchor.constraint(equalToConstant: 200),
            
            imageLoadingIndicator.centerXAnchor.constraint(equalTo: pokemonImageView.centerXAnchor),
            imageLoadingIndicator.centerYAnchor.constraint(equalTo: pokemonImageView.centerYAnchor),
            
            nameLabel.topAnchor.constraint(equalTo: pokemonImageView.bottomAnchor, constant: 24),
            nameLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            nameLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            
            idLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 8),
            idLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            idLabel.trailingAnchor.constraint(equalTo: nameLabel.trailingAnchor),
            
            statsStackView.topAnchor.constraint(equalTo: idLabel.bottomAnchor, constant: 32),
            statsStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            statsStackView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),

            favoriteButton.topAnchor.constraint(equalTo: statsStackView.bottomAnchor, constant: 32),
            favoriteButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 24),
            favoriteButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -24),
            favoriteButton.heightAnchor.constraint(equalToConstant: 56),
            favoriteButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -32)
        ])
    }
    
    private func setupActions() {
        favoriteButton.addTarget(self, action: #selector(favoriteButtonTapped), for: .touchUpInside)
        favoriteButton.addTarget(self, action: #selector(buttonTouchDown), for: .touchDown)
        favoriteButton.addTarget(self, action: #selector(buttonTouchUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
    }
    
    private func setupBindings() {
        viewModel.favoriteStatusDidChange = { [weak self] isFavorite in
            DispatchQueue.main.async {
                self?.updateFavoriteButton(isFavorite: isFavorite)
            }
        }
    }
    
    private func configurePokemonData() {
        let pokemon = viewModel.pokemon
        
        nameLabel.text = pokemon.name.capitalized
        idLabel.text = "#\(pokemon.id)"
   
        let heightInMeters = Double(pokemon.height) / 10.0
        let weightInKg = Double(pokemon.weight) / 10.0
        
        updateStatView(heightStatView, value: String(format: "%.1f m", heightInMeters))
        updateStatView(weightStatView, value: String(format: "%.1f kg", weightInKg))
        
        updateFavoriteButton(isFavorite: viewModel.isFavorite)
    }
    
    private func loadImage() {
        imageLoadTask?.cancel()
        imageLoadingIndicator.startAnimating()
        pokemonImageView.image = nil
        
        imageLoadTask = Task {
            do {
                let image = try await viewModel.loadImage()
                guard !Task.isCancelled else { return }
                
                await MainActor.run {
                    self.imageLoadingIndicator.stopAnimating()
                    self.pokemonImageView.image = image
                }
            } catch {
                guard !Task.isCancelled else { return }
                
                await MainActor.run {
                    self.imageLoadingIndicator.stopAnimating()
                    self.pokemonImageView.image = UIImage(systemName: "photo")
                    self.showImageLoadError(error)
                }
            }
        }
    }
    
    private func showImageLoadError(_ error: Error) {
        let alert = UIAlertController(
            title: "Image Load Error",
            message: "Failed to load Pokemon image: \(error.localizedDescription)",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Retry", style: .default) { [weak self] _ in
            self?.loadImage()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    
    private func createStatView(title: String, value: String) -> UIView {
        let containerView = UIView()
        containerView.backgroundColor = .systemGray6
        containerView.layer.cornerRadius = 12
        containerView.translatesAutoresizingMaskIntoConstraints = false
        
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 16, weight: .medium)
        titleLabel.textColor = .secondaryLabel
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        
        let valueLabel = UILabel()
        valueLabel.text = value
        valueLabel.font = .systemFont(ofSize: 24, weight: .bold)
        valueLabel.textColor = .label
        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        
        containerView.addSubview(titleLabel)
        containerView.addSubview(valueLabel)
        
        NSLayoutConstraint.activate([
            containerView.heightAnchor.constraint(equalToConstant: 80),
            
            titleLabel.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            titleLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            
            valueLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            valueLabel.centerXAnchor.constraint(equalTo: containerView.centerXAnchor),
            valueLabel.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -12)
        ])
        
        return containerView
    }
    
    private func updateStatView(_ statView: UIView, value: String) {
        if let valueLabel = statView.subviews.compactMap({ $0 as? UILabel }).last {
            valueLabel.text = value
        }
    }
    
    private func updateFavoriteButton(isFavorite: Bool) {
        favoriteButton.isSelected = isFavorite
        let title = isFavorite ? "Remove from Favorites" : "Add to Favorites"
        favoriteButton.setTitle(title, for: .normal)
    }
    
    @objc private func favoriteButtonTapped() {
        viewModel.toggleFavorite()
    }
    
    @objc private func buttonTouchDown() {
        favoriteButton.backgroundColor = .systemGray6
    }
    
    @objc private func buttonTouchUp() {
        favoriteButton.backgroundColor = .systemGray6
    }
}

extension UIImage {
    static func from(color: UIColor) -> UIImage {
        let rect = CGRect(x: 0, y: 0, width: 1, height: 1)
        UIGraphicsBeginImageContext(rect.size)
        let context = UIGraphicsGetCurrentContext()
        context?.setFillColor(color.cgColor)
        context?.fill(rect)
        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return image ?? UIImage()
    }
}

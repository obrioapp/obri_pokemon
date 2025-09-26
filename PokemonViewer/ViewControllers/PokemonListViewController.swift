//
//  PokemonListViewController.swift
//  PokemonViewer
//
//  Created by Vlad on 26/09/2025.
//

import UIKit

final class PokemonListViewController: UIViewController {
    private var viewModel: PokemonListViewModelProtocol
    private let imageCache: ImageCacheProtocol
    
    private lazy var tableView: UITableView = {
        let tableView = UITableView()
        tableView.delegate = self
        tableView.dataSource = self
        tableView.rowHeight = 92
        tableView.separatorStyle = .singleLine
        tableView.register(PokemonTableViewCell.self, forCellReuseIdentifier: PokemonTableViewCell.identifier)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        return tableView
    }()
    
    private lazy var favoritesBarButton: UIBarButtonItem = {
        let button = UIBarButtonItem(
            image: UIImage(systemName: "heart.circle"),
            style: .plain,
            target: self,
            action: #selector(favoritesButtonTapped)
        )
        return button
    }()
    
    private lazy var loadingIndicator: UIActivityIndicatorView = {
        let indicator = UIActivityIndicatorView(style: .large)
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        return indicator
    }()
    
    init(viewModel: PokemonListViewModelProtocol, imageCache: ImageCacheProtocol = ImageCache()) {
        self.viewModel = viewModel
        self.imageCache = imageCache
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupBindings()
        viewModel.loadPokemons()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        tableView.reloadData()
        updateFavoritesButton()
    }
    
    private func setupUI() {
        title = "Pokemon"
        view.backgroundColor = .systemBackground
        
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.rightBarButtonItem = favoritesBarButton
        updateFavoritesButton()
        
        view.addSubview(tableView)
        view.addSubview(loadingIndicator)
        
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            
            loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
    
    private func setupBindings() {
        viewModel.pokemonsDidChange = { [weak self] in
            DispatchQueue.main.async {
                self?.tableView.reloadData()
            }
        }
        
        viewModel.loadingDidChange = { [weak self] isLoading in
            DispatchQueue.main.async {
                if isLoading && self?.viewModel.numberOfPokemons() == 0 {
                    self?.loadingIndicator.startAnimating()
                } else {
                    self?.loadingIndicator.stopAnimating()
                }
            }
        }
        
        viewModel.favoritesCountDidChange = { [weak self] _ in
            DispatchQueue.main.async {
                self?.updateFavoritesButton()
            }
        }
        
        viewModel.errorDidOccur = { [weak self] error in
            DispatchQueue.main.async {
                self?.showError(error)
            }
        }
    }
    
    private func updateFavoritesButton() {
        let count = viewModel.favoritesCount
        if count > 0 {
            favoritesBarButton.title = "♥️ \(count)"
            favoritesBarButton.image = nil
        } else {
            favoritesBarButton.title = nil
            favoritesBarButton.image = UIImage(systemName: "heart.circle")
        }
    }
    
    @objc private func favoritesButtonTapped() {
        let alert = UIAlertController(title: "Favorites", message: "You have \(viewModel.favoritesCount) favorite Pokemon!", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
    
    private func showError(_ error: Error) {
        let alert = UIAlertController(title: "Error", message: error.localizedDescription, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Retry", style: .default) { [weak self] _ in
            self?.viewModel.loadPokemons()
        })
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(alert, animated: true)
    }
    
    deinit {
        viewModel.pokemonsDidChange = nil
        viewModel.loadingDidChange = nil
        viewModel.favoritesCountDidChange = nil
        viewModel.errorDidOccur = nil
    }
}

// MARK: - UITableViewDataSource
extension PokemonListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.numberOfPokemons()
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: PokemonTableViewCell.identifier, for: indexPath) as? PokemonTableViewCell else {
            return UITableViewCell()
        }
        
        let pokemon = viewModel.pokemon(at: indexPath.row)
        let isFavorite = viewModel.isFavorite(pokemon)
        
        cell.configure(with: pokemon, isFavorite: isFavorite, imageCache: imageCache)
        cell.delegate = self
        
        return cell
    }
}

// MARK: - UITableViewDelegate
extension PokemonListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let pokemon = viewModel.pokemon(at: indexPath.row)
        let detailViewModel = viewModel.createDetailViewModel(for: pokemon)
        let detailViewController = PokemonDetailViewController(viewModel: detailViewModel)
        
        navigationController?.pushViewController(detailViewController, animated: true)
    }
    
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        let totalPokemons = viewModel.numberOfPokemons()
        
        if indexPath.row >= totalPokemons - 3 {
            viewModel.loadMorePokemons()
        }
    }
    
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let pokemon = viewModel.pokemon(at: indexPath.row)
            
            let alert = UIAlertController(
                title: "Delete Pokemon",
                message: "Are you sure you want to delete \(pokemon.name.capitalized)?",
                preferredStyle: .alert
            )
            
            alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
                self?.viewModel.deletePokemon(at: indexPath.row)
            })
            
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            
            present(alert, animated: true)
        }
    }
}

// MARK: - PokemonTableViewCellDelegate
extension PokemonListViewController: PokemonTableViewCellDelegate {
    func pokemonCellDidTapFavorite(_ cell: PokemonTableViewCell, pokemon: Pokemon) {
        viewModel.toggleFavorite(pokemon)
        
        if let indexPath = tableView.indexPath(for: cell) {
            tableView.reloadRows(at: [indexPath], with: .none)
        }
    }
    
    func pokemonCellDidTapDelete(_ cell: PokemonTableViewCell, pokemon: Pokemon) {
        guard let indexPath = tableView.indexPath(for: cell) else { return }
        
        let alert = UIAlertController(title: "Delete Pokemon", message: "Are you sure you want to delete \(pokemon.name.capitalized)?", preferredStyle: .alert)
        
        alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in
            self?.viewModel.deletePokemon(at: indexPath.row)
        })
        
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        
        present(alert, animated: true)
    }
    
    func pokemonCellDidFailToLoadImage(_ cell: PokemonTableViewCell, error: Error) {
        guard tableView.visibleCells.contains(cell) else { return }
        
        let alert = UIAlertController(
            title: "Image Load Failed",
            message: "Failed to load Pokemon image: \(error.localizedDescription)",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

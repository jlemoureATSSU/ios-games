//
//  CountryRoadPuzzleViewModel.swift
//  test
//
//  Created by Joseph LeMoure on 8/19/26.
//

import Foundation

@Observable
final class CountryRoadPuzzleViewModel {
    private let generator: CountryRoadPuzzleGenerator

    private(set) var puzzle: CountryRoadPuzzle
    private(set) var validation: CountryRoadPuzzleValidationResult

    init(generator: CountryRoadPuzzleGenerator = CountryRoadPuzzleGenerator()) {
        self.generator = generator
        let generatedPuzzle = generator.generate()
        puzzle = generatedPuzzle
        validation = CountryRoadPuzzleValidator.validate(generatedPuzzle)
    }

    func regenerate() {
        let generatedPuzzle = generator.generate()
        puzzle = generatedPuzzle
        validation = CountryRoadPuzzleValidator.validate(generatedPuzzle)
    }
}

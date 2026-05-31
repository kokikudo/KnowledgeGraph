//
//  ContentView.swift
//  KnowledgeGraph
//
//  Created by kudo koki on 2026/05/31.
//

import SwiftUI

struct ContentView: View {
    @State private var viewModel = WeatherViewModel()

    var body: some View {
        WeatherView()
            .environment(viewModel)
    }
}

#Preview {
    ContentView()
}

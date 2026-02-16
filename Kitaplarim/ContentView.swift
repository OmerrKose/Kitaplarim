//
//  ContentView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            LibraryView()
                .tabItem {
                    Label("Library", systemImage: "books.vertical")
                }
            
            ListsView()
                .tabItem {
                    Label("Lists", systemImage: "list.bullet.rectangle")
                }
            
            BookSearchView()
                .tabItem {
                    Label("Add Book", systemImage: "magnifyingglass")
                }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Book.self, LibraryList.self], inMemory: true)
}

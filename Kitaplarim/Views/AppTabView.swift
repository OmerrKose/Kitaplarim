//
//  AppTabView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 15.02.2026.
//

import SwiftUI

struct AppTabView: View {
    var body: some View {
        TabView {
            LibraryView()
                .tabItem {
                    Label("Library", systemImage: "books.vertical")
                }
            
            BookSearchView()
                .tabItem {
                    Label("Add Book", systemImage: "magnifyingglass")
                }
            
            ListsView()
                .tabItem {
                    Label("Lists", systemImage: "list.bullet.rectangle")
                }
        }
    }
}

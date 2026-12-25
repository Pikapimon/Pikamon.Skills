import SwiftUI

@main struct CardZoomDemo: App {
    var body: some Scene { WindowGroup { Gallery() } }
}

@MainActor @Observable final class Recipe: Identifiable {
    let id: String
    let color: Color
    let steps: [String]
    var likes = 0

    init(_ id: String, _ color: Color, _ steps: [String]) {
        self.id = id
        self.color = color
        self.steps = steps
    }
}

struct Gallery: View {
    @State private var recipes = [
        Recipe("Tomato soup", .orange, ["Roast the tomatoes", "Simmer with stock", "Blend until smooth"]),
        Recipe("Green curry", .green, ["Fry the paste", "Add coconut milk"]),
        Recipe("Plum cake", .purple, ["Cream butter and sugar", "Fold in the flour", "Top with plums", "Bake for an hour"])
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Recipes").font(.largeTitle.bold())
                ForEach(recipes) { RecipeCard(recipe: $0, preparesPage: $0.id == recipes.first?.id) }
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }
}

struct RecipeCard: View {
    let recipe: Recipe
    let preparesPage: Bool
    @State private var zoom = CardZoom(background: .secondarySystemGroupedBackground)

    var body: some View {
        CardZoomCard(zoom: zoom, id: recipe.id, preparesPage: preparesPage) {
            RecipeHero(recipe: recipe).background { RecipeBackdrop(recipe: recipe) }
        } page: {
            RecipePage(recipe: recipe, zoom: zoom, rowWidth: zoom.cardWidth.map { $0 - 2 * RecipeHero.inset })
        }
    }
}

struct RecipePage: View {
    let recipe: Recipe
    let zoom: CardZoom
    let rowWidth: CGFloat?

    var body: some View {
        CardZoomPage(zoom: zoom) {
            RecipeHero(recipe: recipe, rowWidth: rowWidth, hidesLike: zoom.cardSize == nil)
        } backdrop: { size in
            RecipeBackdrop(recipe: recipe, size: size)
        } detail: {
            VStack(alignment: .leading, spacing: 16) {
                Text("Method").font(.title2.bold())
                ForEach(1..<13) { Text("Paragraph \($0). Details that only the open page shows.") }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        } actions: {
            LikeButton(recipe: recipe)
        }
    }
}

struct RecipeHero: View {
    static let inset: CGFloat = 16
    let recipe: Recipe
    // Rows keep the card's width while the page widens, so their text never rewraps.
    var rowWidth: CGFloat?
    // The open page has this button in its toolbar. Hide it here without changing the layout.
    var hidesLike = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(recipe.id).font(.title.bold())
                Spacer(minLength: 0)
                LikeButton(recipe: recipe)
                    .opacity(hidesLike ? 0 : 1)
                    .allowsHitTesting(!hidesLike)
                    .accessibilityHidden(hidesLike)
            }
            .frame(maxWidth: rowWidth)
            ForEach(recipe.steps, id: \.self) { step in
                Text(step)
                    .padding(14)
                    .frame(maxWidth: rowWidth ?? .infinity, alignment: .leading)
                    .background(.background, in: .rect(cornerRadius: 14))
            }
        }
        .foregroundStyle(Color.primary)
        .padding(Self.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LikeButton: View {
    let recipe: Recipe

    var body: some View {
        Button("♥ \(recipe.likes)") { recipe.likes += 1 }.buttonStyle(.bordered)
    }
}

struct RecipeBackdrop: View {
    let recipe: Recipe
    // The gradient's size. The color below it always fills the whole area.
    var size: CGSize?

    var body: some View {
        recipe.color.opacity(0.12)
            .overlay(alignment: .topLeading) {
                LinearGradient(colors: [recipe.color.opacity(0.5), recipe.color.opacity(0)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                    .frame(width: size?.width, height: size?.height)
            }
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipped()
    }
}

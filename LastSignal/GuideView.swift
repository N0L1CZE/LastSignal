import SwiftData
import SwiftUI

struct GuideArticle: Decodable, Identifiable {
    struct Topic: Decodable { let heading: String; let body: String }
    struct Source: Decodable { let name: String; let url: URL }

    let id: String
    let category: String
    let title: String
    let summary: String
    let sections: [Topic]
    let warning: String
    let sources: [Source]

    func matches(_ query: String) -> Bool {
        let content = [title, summary, category, warning] + sections.flatMap { [$0.heading, $0.body] }
        return query.isEmpty || content.contains { $0.localizedStandardContains(query) }
    }

    static func bundled() throws -> [GuideArticle] {
        guard let url = Bundle.main.url(forResource: "survival-guide", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode([GuideArticle].self, from: Data(contentsOf: url))
    }
}

struct GuideView: View {
    @Query private var bookmarks: [GuideBookmark]
    @State private var library = Result { try GuideArticle.bundled() }
    @State private var search = ""
    @State private var savedOnly = false
    @State private var category: String?

    var body: some View {
        switch library {
        case .success(let articles):
            let saved = Set(bookmarks.map(\.articleID))
            let results = articles.filter {
                (category == nil || category == $0.category) && (!savedOnly || saved.contains($0.id)) && $0.matches(search)
            }
            List {
                ForEach(Array(Set(results.map(\.category))).sorted(), id: \.self) { topic in
                    Section(topic) {
                        ForEach(results.filter { $0.category == topic }) { article in
                            NavigationLink {
                                ArticleDetail(article: article)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(article.title).font(.headline)
                                    Text(article.summary).font(.subheadline).foregroundStyle(FieldTheme.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .overlay {
                if results.isEmpty {
                    ContentUnavailableView(savedOnly ? "No matching bookmarks" : "No matching articles",
                                           systemImage: "book.closed")
                }
            }
            .searchable(text: $search, prompt: "Search the offline guide")
            .toolbar {
                Menu("Filter articles", systemImage: "line.3.horizontal.decrease") {
                    Toggle("Bookmarks only", isOn: $savedOnly)
                    Picker("Category", selection: $category) {
                        Text("All categories").tag(nil as String?)
                        ForEach(Array(Set(articles.map(\.category))).sorted(), id: \.self) {
                            Text($0).tag(Optional($0))
                        }
                    }
                }
            }
        case .failure(let error):
            ContentUnavailableView("Guide unavailable", systemImage: "book.closed",
                                   description: Text(error.localizedDescription))
        }
    }
}

struct ArticleDetail: View {
    @Environment(\.modelContext) private var context
    @Query private var bookmarks: [GuideBookmark]
    @State private var error: String?
    let article: GuideArticle

    private var bookmark: GuideBookmark? { bookmarks.first { $0.articleID == article.id } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(article.summary).font(.title3)
                ForEach(article.sections.indices, id: \.self) { index in
                    let section = article.sections[index]
                    InstrumentCard(title: section.heading) { Text(section.body) }
                }
                InstrumentCard(title: "Caution") { Text(article.warning) }
                InstrumentCard(title: "Sources") {
                    ForEach(article.sources, id: \.url) { source in
                        Link(source.name, destination: source.url)
                    }
                }
            }.padding()
        }
        .background(FieldTheme.background)
        .navigationTitle(article.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button(bookmark == nil ? "Bookmark article" : "Remove bookmark",
                   systemImage: bookmark == nil ? "bookmark" : "bookmark.fill") {
                if let bookmark { context.delete(bookmark) }
                else { context.insert(GuideBookmark(articleID: article.id)) }
                do { try LocalStore.commit(context) }
                catch { self.error = error.localizedDescription }
            }
        }
        .storageAlert($error)
    }
}

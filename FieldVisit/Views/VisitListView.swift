import Combine
import SwiftUI
import SwiftData
import UIKit

@MainActor
struct VisitListView: View {
    @StateObject private var sync: SyncManager
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Visit.created, order: .reverse) private var visits: [Visit]
    @State private var model = VisitListViewModel()
    let repository: any VisitRepositoryProtocol

    init(repository: any VisitRepositoryProtocol) {
        self.repository = repository
        _sync = StateObject(wrappedValue: SyncManager(repository: repository, endpoint: DemoEndpoint()))
    }

    var body: some View {
        let today = model.today(from: visits)
        let synced = model.syncedCount(in: today)
        NavigationStack {
            List {
                Section {
                    Label(sync.online.map { $0 ? "Online" : "Offline · Saved on device" } ?? "Checking connection",
                          systemImage: sync.online == true ? "wifi" : "wifi.slash")
                    HStack {
                        metric("Visits", today.count)
                        metric("Synced", synced)
                        metric("Waiting", today.count - synced)
                    }
                    if let issue = sync.issue { Text(issue).foregroundStyle(.red) }
                } header: { Text(model.now.formatted(date: .long, time: .omitted)) }
                if today.isEmpty {
                    ContentUnavailableView("No visits yet", systemImage: "storefront",
                                           description: Text("Log your first stop, even offline."))
                }
                ForEach(today) { visit in
                    HStack(alignment: .top) {
                        if let data = visit.photo, let image = UIImage(data: data) {
                            Image(uiImage: image).resizable().scaledToFill()
                                .frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(visit.shop).font(.headline)
                                Spacer()
                                Text(visit.created, style: .time).foregroundStyle(.secondary)
                            }
                            Text(visit.outcome.rawValue).font(.subheadline)
                            if !visit.note.isEmpty { Text(visit.note).foregroundStyle(.secondary) }
                            status(visit).font(.caption.bold())
                        }
                    }.padding(.vertical, 5)
                }
            }
            .navigationTitle("Today’s visits")
            .refreshable { await sync.refresh() }
            .safeAreaInset(edge: .bottom) {
                Button { model.adding = true } label: {
                    Label("Log visit", systemImage: "plus").frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).controlSize(.large).padding().background(.bar)
            }
            .sheet(isPresented: $model.adding) {
                AddVisitView(repository: repository) { Task { await sync.refresh() } }
            }
        }
        .task { sync.start() }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in model.now = Date() }
        .onChange(of: phase) { _, value in
            if value == .active { model.now = Date(); Task { await sync.refresh() } }
        }
    }

    func metric(_ title: String, _ count: Int) -> some View {
        VStack {
            Text(String(count)).font(.title.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity)
    }

    @ViewBuilder func status(_ visit: Visit) -> some View {
        if visit.syncedAt != nil {
            Label("Synced", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        } else if sync.uploading == visit.id {
            Label("Syncing", systemImage: "arrow.triangle.2.circlepath")
        } else if visit.failures > 0 {
            Button("Failed · Retry now") { Task { await sync.refresh(visit.id) } }
                .buttonStyle(.borderless).disabled(sync.online != true)
        } else {
            Label("Pending", systemImage: "clock").foregroundStyle(.orange)
        }
    }
}

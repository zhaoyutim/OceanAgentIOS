import SwiftUI

struct AboutView: View {
    var body: some View {
        ZStack {
            ScreenBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    DashboardCard(title: "OceanScope", subtitle: "Marine intelligence dashboard") {
                        Text("OceanScope combines tuna PFZ context with navigation-safety layers in a lightweight operations dashboard built entirely in SwiftUI.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.76))
                    }

                    DashboardCard(title: "Data Sources", subtitle: "Current demo assumptions") {
                        Text("PFZ inputs: SST, chlorophyll-a, SLA / ADT, surface current, salinity, mixed layer depth, and dissolved oxygen.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.76))
                        Text("Navigation inputs: wind, gust, wave height, wave period, pressure, precipitation, tropical storm markers, and active alerts.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.76))
                        Text("The live app now reads from the local OceanAgent backend at `/api/v1/pfz/*`, `/api/v1/nav/*`, `/api/v1/storms/current`, and `/api/v1/alerts/active`. PFZ layers are adapted from the backend tuna hotspot dataset, while navigation layers come from OceanAgent's marine route sampler.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }

                    DashboardCard(title: "Architecture", subtitle: "Demo app implementation choices") {
                        Text("MVVM keeps view state isolated from services and scoring logic. MapKit renders lightweight point overlays today, and the shared provider interfaces keep the app ready for future raster tiles or WMS layers.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.76))
                    }
                }
                .padding()
            }
        }
        .navigationTitle("About")
    }
}

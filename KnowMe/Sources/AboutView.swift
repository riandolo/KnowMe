//
//  AboutView.swift
//  KnowMe
//
//  Created by Useful Toys
//  Copyright © 2026 Useful Toys. All rights reserved.
//

import SwiftUI

struct AboutView: View {

    @State private var showingAcknowledgments = false

    var body: some View {
        VStack(spacing: 0) {

            // Icon
            if let icon = NSImage(named: NSImage.applicationIconName) {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 96, height: 96)
                    .padding(.top, 32)
                    .padding(.bottom, 12)
                    .accessibilityLabel("KnowMe application icon")
                    .accessibilityAddTraits(.isImage)
            }

            // Name
            Text("KnowMe")
                .font(.title2.bold())

            // Version
            Text(versionString)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.top, 2)

            Divider()
                .padding(.horizontal, 24)
                .padding(.vertical, 16)

            // Description
            Text("Know your Mac at a glance.")
                .font(.callout)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 24)

            Spacer().frame(height: 12)

            // Copyright
            Text(copyrightString)
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer().frame(height: 6)

            // Disclaimer
            Text("Provided \"as is\", without warranty of any kind.")
                .font(.caption2)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 24)

            Spacer().frame(height: 8)

            // Website
            if let url = URL(string: "https://usefultoys.me") {
                Link("usefultoys.me", destination: url)
                    .font(.caption)
                    .accessibilityLabel("Visit Useful Toys website")
            }

            Spacer().frame(height: 10)

            // Acknowledgments
            Button("Acknowledgments") {
                showingAcknowledgments = true
            }
            .buttonStyle(.link)
            .font(.caption)
            .padding(.bottom, 28)
            .accessibilityLabel("Show third-party acknowledgments")
        }
        .frame(width: 280, height: 440)
        .sheet(isPresented: $showingAcknowledgments) {
            AcknowledgmentsView()
        }
    }

    private var versionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Version \(version) (\(build))"
    }
    
    private var copyrightString: String {
        let currentYear = Calendar.current.component(.year, from: Date())
        if currentYear > 2026 {
            return "© 2026-\(currentYear) Useful Toys. All rights reserved."
        } else {
            return "© 2026 Useful Toys. All rights reserved."
        }
    }
}

struct AcknowledgmentsView: View {

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {

            HStack {
                Text("Acknowledgments")
                    .font(.headline)
                Spacer()
                Button("Done") {
                    dismiss()
                }
            }
            .padding()

            Divider()

            ScrollView {
                Text(acknowledgmentsText)
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
        }
        .frame(width: 520, height: 460)
    }

    private var acknowledgmentsText: String {
        guard let url = Bundle.main.url(forResource: "Credits", withExtension: "rtf"),
              let attributed = try? NSAttributedString(
                url: url,
                options: [.documentType: NSAttributedString.DocumentType.rtf],
                documentAttributes: nil
              ) else {
            return "Acknowledgments not available."
        }
        return attributed.string
    }
}

//
//  ContentView.swift
//  github profile
//
//  Created by Anuj Singh Thakur on 14/12/26.
//

import SwiftUI
import Foundation

// MARK: - GitHub User Model

struct GitHubUser: Codable {
    let login: String
    let name: String?
    let bio: String?
    let avatar_url: String
}

// MARK: - Main App

struct ContentView: View {

    @State private var username = ""
    @State private var githubUser: GitHubUser?
    @State private var isLoading = false
    @State private var errorMessage = ""

    var body: some View {

        VStack(spacing: 20) {

            // App Heading

            Text("GitHub Profile Finder version 2  ")
                .font(.largeTitle)
                .bold()

            // Username Input

            TextField("Enter GitHub username", text: $username)
                .textFieldStyle(.roundedBorder)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

            // Search Button

            Button {
                Task {
                    await fetchUser()
                }
            } label: {
                Text("Search Profile")
                    .bold()
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
            }
            .disabled(isLoading || username.isEmpty)

            // Loading Indicator

            if isLoading {
                ProgressView("Searching...")
            }

            // Error Message

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }

            // User Profile

            if let user = githubUser {

                AsyncImage(url: URL(string: user.avatar_url)) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    ProgressView()
                }
                .frame(width: 130, height: 130)
                .clipShape(Circle())

                Text(user.name ?? user.login)
                    .font(.title)
                    .bold()

                Text("@\(user.login)")
                    .foregroundStyle(.secondary)

                Text(user.bio ?? "No bio available")
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

            }

            Spacer()
        }
        .padding()
    }

    // MARK: - Fetch GitHub User

    @MainActor
    func fetchUser() async {

        let trimmedUsername = username.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedUsername.isEmpty else {
            errorMessage = "Please enter a username."
            return
        }

        guard trimmedUsername.allSatisfy({
            $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-")
        }) else {
            errorMessage = "Please enter a valid GitHub username."
            return
        }

        isLoading = true
        errorMessage = ""
        githubUser = nil

        defer {
            isLoading = false
        }

        guard let url = URL(
            string: "https://api.github.com/users/\(trimmedUsername)"
        ) else {
            errorMessage = "Invalid URL."
            return
        }

        var request = URLRequest(url: url)
        request.setValue(
            "application/vnd.github+json",
            forHTTPHeaderField: "Accept"
        )
        request.setValue(
            "GitHubProfileFinder",
            forHTTPHeaderField: "User-Agent"
        )

        do {

            let (data, response) = try await URLSession.shared.data(
                for: request
            )

            guard let httpResponse = response as? HTTPURLResponse else {
                errorMessage = "Invalid server response."
                return
            }

            guard httpResponse.statusCode == 200 else {
                errorMessage = httpResponse.statusCode == 404
                    ? "GitHub user not found!"
                    : "Something went wrong. Try again."
                return
            }

            let user = try JSONDecoder().decode(
                GitHubUser.self,
                from: data
            )

            githubUser = user

        } catch {
            errorMessage = "Network error: \(error.localizedDescription)"
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}

//
//  ScannerSheetView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.02.2026.
//

import SwiftUI

struct ScannerSheetView: View {
    let viewModel: ScannerViewModel
    @Binding var isScanning: Bool
    let onShowScannedList: () -> Void
    let onDismiss: () -> Void

    @State private var inactivityTimer: Timer?
    @State private var showInactivityAlert = false

    // Genie animation state
    @State private var flyingBooks: [FlyingBook] = []
    @State private var badgeFrame: CGRect = .zero
    @State private var isCameraReady = false

    // Viewfinder dimensions
    private let viewfinderWidth: CGFloat = 280
    private let viewfinderHeight: CGFloat = 180
    private let cornerRadius: CGFloat = 16

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Camera View (blurred & paused during lookup)
                ScannerView(viewModel: viewModel, isScanning: .init(
                    get: { isScanning && !viewModel.isLookingUp },
                    set: { isScanning = $0 }
                ))
                .ignoresSafeArea()
                .blur(radius: viewModel.isLookingUp ? 12 : 0)
                .animation(.easeInOut(duration: 0.25), value: viewModel.isLookingUp)

                // Camera warmup overlay
                if !isCameraReady {
                    Color.black.ignoresSafeArea()
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.4)
                        Text("Kamera başlatılıyor...")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }

                // Dimmed overlay with precise cutout
                let centerX = geometry.size.width / 2
                let centerY = geometry.size.height / 2

                ZStack {
                    Color.black.opacity(viewModel.isLookingUp ? 0.7 : 0.5).ignoresSafeArea()
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .frame(width: viewfinderWidth, height: viewfinderHeight)
                        .position(x: centerX, y: centerY)
                        .blendMode(.destinationOut)
                }
                .compositingGroup()
                .allowsHitTesting(false)

                // Viewfinder White border
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(viewModel.isLookingUp ? Color.indigo : Color.white, lineWidth: 3)
                    .frame(width: viewfinderWidth, height: viewfinderHeight)
                    .position(x: centerX, y: centerY)
                    .shadow(color: viewModel.isLookingUp ? Color.indigo.opacity(0.8) : Color.white.opacity(0.5), radius: 8)
                    .allowsHitTesting(false)

                // ─── Center Glassmorphic Lookup HUD ─────────────────────────────
                if viewModel.isLookingUp {
                    VStack(spacing: 16) {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.4)

                        VStack(spacing: 4) {
                            Text("Kitap Bilgileri Aranıyor...")
                                .font(.headline.bold())
                                .foregroundStyle(.white)
                            Text("Lütfen kamerayı sabit tutun")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 22)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.ultraThinMaterial)
                            .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.3), lineWidth: 1))
                    )
                    .shadow(color: .black.opacity(0.3), radius: 16, x: 0, y: 8)
                    .transition(.scale.combined(with: .opacity))
                    .position(x: centerX, y: centerY)
                }

                // UI Controls
                VStack {
                    HStack {
                        Button { onDismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title)
                                .foregroundStyle(.white.opacity(0.9))
                                .shadow(radius: 4)
                        }
                        .padding()
                        Spacer()
                    }

                    Spacer()

                    // Scanned Books badge — capture its frame for genie target
                    Button { onShowScannedList() } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "books.vertical.fill")
                            Text("Taranan Kitaplar").fontWeight(.semibold)
                            if viewModel.scannedCount > 0 {
                                Text("\(viewModel.scannedCount)")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(.white.opacity(0.3))
                                    .clipShape(Capsule())
                            }
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                        .background(.ultraThinMaterial)
                        .clipShape(Capsule())
                        .shadow(radius: 4)
                    }
                    .background(
                        GeometryReader { bp in
                            Color.clear.onAppear {
                                badgeFrame = bp.frame(in: .global)
                            }
                        }
                    )
                    .padding(.bottom, 40)

                    if let error = viewModel.lastError {
                        Text(error)
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(.red.opacity(0.85))
                            .clipShape(Capsule())
                            .padding(.bottom, 8)
                    }
                }

                // Genie flying book cards
                ForEach(flyingBooks) { fb in
                    GenieBookCard(
                        item: fb.item,
                        startPosition: CGPoint(x: centerX, y: centerY),
                        endPosition: CGPoint(
                            x: badgeFrame.midX - geometry.frame(in: .global).minX,
                            y: badgeFrame.midY - geometry.frame(in: .global).minY
                        ),
                        onFinish: {
                            flyingBooks.removeAll { $0.id == fb.id }
                        }
                    )
                }
            }
        }
        .ignoresSafeArea()
        .onAppear {
            viewModel.lastError = nil
            startInactivityTimer()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                withAnimation(.easeOut(duration: 0.3)) {
                    isCameraReady = true
                }
            }
        }
        .onDisappear {
            stopInactivityTimer()
        }
        .onChange(of: viewModel.scannedCount) { oldValue, newValue in
            if newValue > oldValue, let lastBook = viewModel.scannedBooks.last {
                resetInactivityTimer()
                HapticManager.notification(.success)
                let fb = FlyingBook(item: lastBook)
                flyingBooks.append(fb)
            }
        }
        .alert("Tarayıcı Beklemede", isPresented: $showInactivityAlert) {
            Button("Taramaya Devam Et") { resetInactivityTimer() }
            Button("Kapat", role: .cancel) { handleTimeoutClose() }
        } message: {
            Text("30 saniyedir herhangi bir barkod taranmadı. Taramaya devam etmek istiyor musunuz?")
        }
        .logViewAppearance("ScannerSheetView")
    }

    private func handleTimeoutClose() {
        if viewModel.scannedCount > 0 { onShowScannedList() } else { onDismiss() }
    }

    private func startInactivityTimer() {
        inactivityTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: false) { _ in
            showInactivityAlert = true
        }
    }
    private func stopInactivityTimer() {
        inactivityTimer?.invalidate()
        inactivityTimer = nil
    }
    private func resetInactivityTimer() {
        stopInactivityTimer()
        startInactivityTimer()
    }
}

// MARK: - Genie Animation Support

private struct FlyingBook: Identifiable {
    let id = UUID()
    let item: BookItem
}

private struct GenieBookCard: View {
    let item: BookItem
    let startPosition: CGPoint
    let endPosition: CGPoint
    let onFinish: () -> Void

    @State private var offset: CGSize = .zero
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0
    @State private var rotation: Double = 0

    var body: some View {
        HStack(spacing: 8) {
            Group {
                if let url = item.thumbnailURL {
                    AsyncImage(url: url) { img in
                        img.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.gray.opacity(0.4)
                    }
                } else {
                    Color.gray.opacity(0.4)
                        .overlay(Image(systemName: "book.closed").foregroundStyle(.white))
                }
            }
            .frame(width: 28, height: 40)
            .clipShape(RoundedRectangle(cornerRadius: 4))

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.caption.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let author = item.authors.first {
                    Text(author)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(radius: 6)
        .scaleEffect(scale)
        .opacity(opacity)
        .rotationEffect(.degrees(rotation))
        .offset(offset)
        .position(startPosition)
        .onAppear {
            let dx = endPosition.x - startPosition.x
            let dy = endPosition.y - startPosition.y

            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) {
                scale = 1.1
            }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.8).delay(0.15)) {
                offset = CGSize(width: dx, height: dy)
                scale = 0.15
                rotation = Double.random(in: -20...20)
            }
            withAnimation(.easeIn(duration: 0.15).delay(0.55)) {
                opacity = 0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
                onFinish()
            }
        }
    }
}

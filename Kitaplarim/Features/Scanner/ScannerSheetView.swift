//
//  ScannerSheetView.swift
//  Kitaplarim
//
//  Created by Ömer Köse on 20.02.2026.
//

import SwiftUI
import AVFoundation
struct ScannerSheetView: View {
    let viewModel: ScannerViewModel
    @Binding var isScanning: Bool
    let onShowScannedList: () -> Void
    let onDismiss: () -> Void

    @State private var controller = BarcodeCaptureController()
    @State private var inactivityTimer: Timer?
    @State private var showInactivityAlert = false
    @AppStorage("scannerBeepEnabled") private var scannerBeepEnabled: Bool = true
    // Genie animation state
    @State private var flyingBooks: [FlyingBook] = []
    @State private var badgeFrame: CGRect = .zero


    // Viewfinder dimensions
    private let viewfinderWidth: CGFloat = 280
    private let viewfinderHeight: CGFloat = 180
    private let cornerRadius: CGFloat = 16

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Camera View (blurred & paused during lookup)
                ScannerView(controller: controller, viewModel: viewModel, isScanning: $isScanning)
                    .ignoresSafeArea()

                // Camera warmup overlay
                if !controller.isSessionRunning {
                    ZStack {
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
                    .transition(.opacity)
                }

                // Dimmed overlay with precise cutout
                let centerX = geometry.size.width / 2
                let centerY = geometry.size.height / 2

                ZStack {
                    Color.black.opacity(0.5).ignoresSafeArea()
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .frame(width: viewfinderWidth, height: viewfinderHeight)
                        .position(x: centerX, y: centerY)
                        .blendMode(.destinationOut)
                }
                .compositingGroup()
                .allowsHitTesting(false)

                // Viewfinder White border
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(viewModel.isLookingUp ? AppColors.primary : Color.white, lineWidth: 2.5)
                    .frame(width: viewfinderWidth, height: viewfinderHeight)
                    .position(x: centerX, y: centerY)
                    .shadow(color: viewModel.isLookingUp ? AppColors.primary.opacity(0.8) : Color.white.opacity(0.4), radius: 6)
                    .allowsHitTesting(false)

                // UI Controls
                VStack {
                    HStack(spacing: AppSpacing.sm) {
                        Button {
                            controller.stopSession()
                            onDismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title)
                                .foregroundStyle(.white.opacity(0.9))
                                .shadow(radius: 4)
                        }
                        .accessibilityLabel("Kapat")

                        Spacer()

                        Button {
                            scannerBeepEnabled.toggle()
                        } label: {
                            Image(systemName: scannerBeepEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                .font(.title2)
                                .foregroundStyle(scannerBeepEnabled ? .white.opacity(0.9) : .white.opacity(0.6))
                                .padding(8)
                                .background(.ultraThinMaterial)
                                .clipShape(Circle())
                                .shadow(radius: 4)
                        }
                        .accessibilityLabel(scannerBeepEnabled ? "Bip sesini kapat" : "Bip sesini aç")
                        .accessibilityValue(scannerBeepEnabled ? "Açık" : "Kapalı")

                        if controller.hasTorch {
                            Button {
                                controller.toggleTorch()
                            } label: {
                                Image(systemName: controller.isTorchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                                    .font(.title2)
                                    .foregroundStyle(controller.isTorchOn ? .yellow : .white.opacity(0.9))
                                    .padding(8)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                                    .shadow(radius: 4)
                            }
                            .disabled(!controller.isTorchAvailable)
                            .accessibilityLabel(controller.isTorchOn ? "Flaş ışığını kapat" : "Flaş ışığını aç")
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 50)

                    Spacer()

                    // Scanned Books badge — capture its frame for genie target
                    Button {
                        controller.stopSession()
                        onShowScannedList()
                    } label: {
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
        .animation(.easeOut(duration: 0.3), value: controller.isSessionRunning)
        .ignoresSafeArea()
        .onAppear {
            viewModel.lastError = nil
            startInactivityTimer()
            controller.startSession()
        }
        .onDisappear {
            controller.stopSession()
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
        .alert(
            "Barkod Sorgulanamadı",
            isPresented: Binding(
                get: { viewModel.lastError != nil },
                set: { if !$0 { viewModel.lastError = nil } }
            )
        ) {
            Button("Devam Et") {
                viewModel.lastError = nil
                resetInactivityTimer()
            }
            Button("Tarayıcıyı Kapat", role: .cancel) {
                viewModel.lastError = nil
                handleTimeoutClose()
            }
        } message: {
            Text(viewModel.lastError ?? "Sunucuya şu anda bağlanılamıyor")
        }
        .logViewAppearance("ScannerSheetView")
        .blockingLoading(viewModel.isLookingUp)
    }

    private func handleTimeoutClose() {
        controller.stopSession()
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
                    CachedAsyncImage(url: url) { img in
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
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(750))
                onFinish()
            }
        }
    }
}

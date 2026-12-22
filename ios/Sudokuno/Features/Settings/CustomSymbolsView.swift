import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// Réglages › Apparence › Mes symboles : jeux de symboles faits de ses propres images (10 au plus).
struct CustomSymbolsView: View {
    private var library = CustomSymbolLibrary.shared
    @State private var newName = ""
    @State private var creating = false
    @State private var error: SymbolImportError?

    var body: some View {
        Form {
            Section {
                ForEach(library.sets) { info in
                    NavigationLink {
                        CustomSymbolSetEditor(id: info.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(info.name)
                                Spacer()
                                let missing = library.missingCount(info.id)
                                Text(missing > 0 ? L("Il manque %lld images", missing) : L("Complet"))
                                    .font(.caption).foregroundStyle(missing > 0 ? Palette.flameStart : .secondary)
                            }
                            HStack(spacing: 4) {
                                ForEach(1...9, id: \.self) { d in
                                    thumb(info.id, d).frame(width: 26, height: 26)
                                }
                            }
                        }
                    }
                    .accessibilityIdentifier("customSet-\(info.name)")
                }
                Button {
                    newName = L("Mes symboles %lld", library.sets.count + 1)
                    creating = true
                } label: {
                    Label(L("Nouveau jeu de symboles"), systemImage: "plus")
                }
                .disabled(library.sets.count >= CustomSymbolLibrary.maxSets)
                .accessibilityIdentifier("newCustomSet")
            } footer: {
                Text(L("Choisis une image pour chacun des chiffres 1 à 9, depuis tes photos ou depuis Fichiers (PNG, JPEG, HEIC ou SVG). Les images sont réduites et gardées sur cet appareil seulement : elles ne sont jamais envoyées, et une grille partagée n'emporte que son code, jamais tes images. 10 jeux au plus."))
            }
        }
        .navigationTitle(L("Mes symboles"))
        .alert(L("Nouveau jeu de symboles"), isPresented: $creating) {
            TextField(L("Nom"), text: $newName)
            Button(L("Créer")) {
                do { try library.create(name: newName.trimmingCharacters(in: .whitespaces).isEmpty ? L("Mes symboles") : newName) } catch { self.error = error as? SymbolImportError ?? .tooManySets }
            }
            Button(L("Fermer"), role: .cancel) {}
        }
        .alert(L("Import impossible"), isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(error?.message ?? "")
        }
    }

    @ViewBuilder
    private func thumb(_ id: String, _ d: Int) -> some View {
        if let image = library.image(id, digit: d) {
            Image(uiImage: image).resizable().scaledToFit()
        } else {
            RoundedRectangle(cornerRadius: 5).strokeBorder(.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3]))
                .overlay(Text("\(d)").font(.caption2).foregroundStyle(.secondary))
        }
    }
}

/// Un set personnel : nom, 9 emplacements, suppression.
struct CustomSymbolSetEditor: View {
    let id: String
    private var library = CustomSymbolLibrary.shared
    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingKey.symbolSet) private var symbolSet = SymbolSet.digits.rawValue
    @State private var name = ""
    @State private var slot: Int?
    @State private var askSource = false
    @State private var showPhotos = false
    @State private var showFiles = false
    @State private var photo: PhotosPickerItem?
    @State private var cropping: CropRequest?
    @State private var error: SymbolImportError?
    @State private var confirmDelete = false
    @State private var loading = false

    init(id: String) { self.id = id }

    struct CropRequest: Identifiable {
        let id = UUID()
        let digit: Int
        let image: CGImage
    }

    var body: some View {
        Form {
            Section(L("Nom")) {
                TextField(L("Nom"), text: $name)
                    .onSubmit { library.rename(id, to: name) }
                    .accessibilityIdentifier("customSetName")
            }
            Section {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(1...9, id: \.self) { d in
                        Button {
                            slot = d
                            askSource = true
                        } label: {
                            ZStack(alignment: .topLeading) {
                                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Palette.board)
                                if let image = library.image(id, digit: d) {
                                    Image(uiImage: image).resizable().scaledToFit().padding(10)
                                } else {
                                    Image(systemName: "plus").font(.title2).foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                }
                                Text("\(d)").font(.headline).foregroundStyle(Palette.entry).padding(6)
                            }
                            .aspectRatio(1, contentMode: .fit)
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Palette.gridLine))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(library.image(id, digit: d) == nil ? L("Chiffre %lld : choisir une image", d)
                                                                                : L("Chiffre %lld : remplacer l'image", d))
                        .accessibilityIdentifier("slot-\(d)")
                    }
                }
                .padding(.vertical, 4)
                if loading { ProgressView() }
            } header: {
                Text(L("Images"))
            } footer: {
                let missing = library.missingCount(id)
                Text(missing > 0 ? L("Il manque %lld images : le jeu pourra être choisi quand les 9 chiffres auront la leur.", missing)
                                 : L("Le jeu est complet : choisis-le dans Apparence › Symboles."))
            }
            Section {
                Button(L("Supprimer ce jeu"), role: .destructive) { confirmDelete = true }
                    .accessibilityIdentifier("deleteCustomSet")
            }
        }
        .navigationTitle(library.info(id)?.name ?? "")
        .onAppear { name = library.info(id)?.name ?? "" }
        .onDisappear { library.rename(id, to: name) }
        .confirmationDialog(L("Image du chiffre %lld", slot ?? 0), isPresented: $askSource, titleVisibility: .visible) {
            Button(L("Photothèque")) { showPhotos = true }
            Button(L("Fichiers")) { showFiles = true }
        }
        .photosPicker(isPresented: $showPhotos, selection: $photo, matching: .images)
        .onChange(of: photo) { _, item in
            guard let item, let d = slot else { return }
            photo = nil
            loading = true
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                loading = false
                guard let data else { error = .unreadable; return }
                await importData(data, digit: d, svg: false)
            }
        }
        .fileImporter(isPresented: $showFiles, allowedContentTypes: [.png, .jpeg, .heic, .svg]) { result in
            guard let d = slot, case .success(let url) = result else { return }
            Task { await importFile(url, digit: d) }
        }
        .sheet(item: $cropping) { request in
            SymbolCropView(image: request.image) { crop in
                library.setImage(id, digit: request.digit, png: SymbolImport.png(request.image, crop: crop))
                cropping = nil
            } onCancel: {
                cropping = nil
            }
        }
        .confirmationDialog(L("Supprimer ce jeu de symboles ?"), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(L("Supprimer"), role: .destructive) {
                if symbolSet == CustomSymbolLibrary.settingValue(id) { symbolSet = SymbolSet.digits.rawValue }
                library.delete(id)
                dismiss()
            }
        } message: {
            Text(L("Ses images seront effacées de cet appareil."))
        }
        .alert(L("Import impossible"), isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(error?.message ?? "")
        }
    }

    private func importFile(_ url: URL, digit: Int) async {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        // Taille vérifiée avant de lire le fichier.
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        let isSVG = UTType(filenameExtension: url.pathExtension)?.conforms(to: .svg) ?? false
        guard size <= (isSVG ? SVGCheck.maxBytes : SymbolImport.maxFileBytes) else { error = .fileTooBig; return }
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { error = .unreadable; return }
        await importData(data, digit: digit, svg: isSVG)
    }

    private func importData(_ data: Data, digit: Int, svg: Bool) async {
        do {
            let image: CGImage
            if svg {
                loading = true
                defer { loading = false }
                let raster = try await SVGRasterizer.rasterize(data)
                guard let png = raster.pngData() else { throw SymbolImportError.svgFailed }
                image = try SymbolImport.decode(png)
            } else {
                image = try SymbolImport.decode(data)
            }
            cropping = CropRequest(digit: digit, image: image)
        } catch let e as SymbolImportError {
            error = e
        } catch {
            self.error = .unreadable
        }
    }
}

/// Recadrage carré : déplacer et zoomer, puis l'image est réduite à 256 px.
struct SymbolCropView: View {
    let image: CGImage
    let onDone: (CGRect) -> Void
    let onCancel: () -> Void
    @State private var zoom: CGFloat = 1
    @State private var baseZoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero
    private let side: CGFloat = 280

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                let size = drawnSize
                Image(uiImage: UIImage(cgImage: image))
                    .resizable()
                    .frame(width: size.width, height: size.height)
                    .offset(offset)
                    .frame(width: side, height: side)
                    .background(Color.secondary.opacity(0.15))
                    .clipShape(.rect(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Palette.accent, lineWidth: 2))
                    .gesture(SimultaneousGesture(
                        DragGesture().onChanged { v in
                            offset = clamp(CGSize(width: baseOffset.width + v.translation.width, height: baseOffset.height + v.translation.height))
                        }.onEnded { _ in baseOffset = offset },
                        MagnifyGesture().onChanged { v in
                            zoom = min(4, max(1, baseZoom * v.magnification))
                            offset = clamp(offset)
                        }.onEnded { _ in baseZoom = zoom; baseOffset = offset }))
                    .accessibilityLabel(L("Image à recadrer"))
                // Curseur progressif (zoom = 4^t) : le début de la course règle finement, la fin va jusqu'à ×4.
                Slider(value: Binding(get: { log(Double(min(zoom, 4))) / log(4) },
                                      set: { zoom = CGFloat(pow(4, $0)); baseZoom = zoom; offset = clamp(offset); baseOffset = offset }), in: 0...1) {
                    Text(L("Zoom"))
                }
                .padding(.horizontal, 40)
                // Déplacer sans glisser : quatre flèches et « Centrer » (le glissé et le pincement restent possibles).
                // « Centrer » sous les flèches : sur une seule ligne, la rangée touchait les bords de l'écran (et
                // débordait avec un texte plus grand). Hauteur de 44 pt dans le libellé : c'est la zone touchable.
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        moveButton("arrow.left", L("Déplacer l'image vers la gauche"), id: "cropLeft", dx: -1, dy: 0)
                        moveButton("arrow.up", L("Déplacer l'image vers le haut"), id: "cropUp", dx: 0, dy: -1)
                        moveButton("arrow.down", L("Déplacer l'image vers le bas"), id: "cropDown", dx: 0, dy: 1)
                        moveButton("arrow.right", L("Déplacer l'image vers la droite"), id: "cropRight", dx: 1, dy: 0)
                    }
                    Button {
                        withAnimation(Motion.animation(.snappy)) { offset = .zero; baseOffset = .zero }
                    } label: {
                        Text(L("Centrer")).frame(minWidth: 88, minHeight: 44)
                    }
                    .buttonStyle(.glass)
                    .disabled(offset == .zero)
                    .accessibilityIdentifier("cropCenter")
                }
                Text(L("Zoome avec le curseur, déplace l'image avec les flèches (ou fais-la glisser), puis touche OK."))
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                Spacer()
            }
            .padding(.top, 30)
            .navigationTitle(L("Recadrer"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Fermer"), action: onCancel) }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("OK")) { onDone(cropRect) }.accessibilityIdentifier("cropDone")
                }
            }
        }
    }

    /// Une flèche : déplace l'image d'un dixième du cadre (sans sortir l'image du carré). Grisée en butée.
    private func moveButton(_ symbol: String, _ label: String, id: String, dx: CGFloat, dy: CGFloat) -> some View {
        let step = side / 10
        let target = clamp(CGSize(width: offset.width + dx * step, height: offset.height + dy * step))
        return Button {
            withAnimation(Motion.animation(.snappy)) { offset = target; baseOffset = target }
        } label: {
            Image(systemName: symbol).frame(width: 44, height: 44)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .disabled(target == offset)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    /// Taille de l'image affichée : remplit le carré, multipliée par le zoom.
    private var drawnSize: CGSize {
        let k = side / CGFloat(min(image.width, image.height)) * zoom
        return CGSize(width: CGFloat(image.width) * k, height: CGFloat(image.height) * k)
    }

    private func clamp(_ o: CGSize) -> CGSize {
        let s = drawnSize
        let mx = max(0, (s.width - side) / 2), my = max(0, (s.height - side) / 2)
        return CGSize(width: min(mx, max(-mx, o.width)), height: min(my, max(-my, o.height)))
    }

    /// Carré visible, en pixels de l'image.
    private var cropRect: CGRect {
        let s = drawnSize
        let k = s.width / CGFloat(image.width)
        let originX = (side - s.width) / 2 + offset.width
        let originY = (side - s.height) / 2 + offset.height
        return CGRect(x: -originX / k, y: -originY / k, width: side / k, height: side / k)
    }
}

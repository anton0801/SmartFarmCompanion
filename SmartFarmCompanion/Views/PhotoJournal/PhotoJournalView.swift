import SwiftUI

struct PhotoJournalView: View {
    @EnvironmentObject var photoJournalVM: PhotoJournalViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var showAdd = false
    @State private var selectedCategory: PhotoCategory? = nil
    @State private var selectedEntry: PhotoEntry? = nil

    let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var filteredEntries: [PhotoEntry] {
        photoJournalVM.entriesFor(category: selectedCategory)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Category filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        CategoryFilterChip(label: "All", icon: "photo.stack.fill",
                                          isSelected: selectedCategory == nil,
                                          color: .farmGreen) {
                            withAnimation { selectedCategory = nil }
                        }
                        ForEach(PhotoCategory.allCases, id: \.self) { cat in
                            CategoryFilterChip(label: cat.rawValue, icon: cat.icon,
                                              isSelected: selectedCategory == cat,
                                              color: .farmGreen) {
                                withAnimation { selectedCategory = cat }
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                if filteredEntries.isEmpty {
                    FarmEmptyState(
                        icon: "photo.stack.fill",
                        title: "No Photos Yet",
                        message: "Start building your farm photo journal.",
                        buttonTitle: "Add Photo"
                    ) { showAdd = true }
                } else {
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(filteredEntries) { entry in
                            PhotoThumbnailCell(entry: entry)
                                .onTapGesture { selectedEntry = entry }
                        }
                    }
                    .padding(.horizontal, 12)
                }

                Spacer(minLength: 20)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Photo Journal")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAdd = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.farmGreen)
                }
            }
        }
        .sheet(isPresented: $showAdd) { AddPhotoEntryView() }
        .sheet(item: $selectedEntry) { entry in PhotoDetailView(entry: entry) }
    }
}

struct CategoryFilterChip: View {
    let label: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 12))
                Text(label).font(FarmFont.caption(12))
            }
            .foregroundColor(isSelected ? .white : color)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isSelected ? color : color.opacity(0.1))
            .cornerRadius(20)
        }
    }
}

struct PhotoThumbnailCell: View {
    let entry: PhotoEntry
    @State private var appeared = false

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let data = entry.imageData, let img = UIImage(data: data) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 110)
                    .clipped()
                    .cornerRadius(10)
            } else {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.farmGreen.opacity(0.15))
                    .frame(height: 110)
                    .overlay(
                        VStack(spacing: 4) {
                            Image(systemName: entry.category.icon)
                                .font(.system(size: 22))
                                .foregroundColor(.farmGreen.opacity(0.5))
                            Text(entry.category.rawValue)
                                .font(FarmFont.caption(9))
                                .foregroundColor(.secondary)
                        }
                    )
            }

            // Category badge
            Image(systemName: entry.category.icon)
                .font(.system(size: 10))
                .foregroundColor(.white)
                .padding(4)
                .background(Color.black.opacity(0.5))
                .cornerRadius(6)
                .padding(5)
        }
        .scaleEffect(appeared ? 1 : 0.9)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7).delay(0.05)) {
                appeared = true
            }
        }
    }
}

struct PhotoDetailView: View {
    let entry: PhotoEntry
    @EnvironmentObject var photoJournalVM: PhotoJournalViewModel
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    if let data = entry.imageData, let img = UIImage(data: data) {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .cornerRadius(16)
                            .padding(.horizontal)
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.farmGreen.opacity(0.1))
                            .frame(height: 200)
                            .overlay(
                                Image(systemName: entry.category.icon)
                                    .font(.system(size: 48))
                                    .foregroundColor(.farmGreen.opacity(0.4))
                            )
                            .padding(.horizontal)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text(entry.title)
                            .font(FarmFont.title(22))
                        if !entry.caption.isEmpty {
                            Text(entry.caption)
                                .font(FarmFont.body())
                                .foregroundColor(.secondary)
                        }
                        HStack(spacing: 12) {
                            Label(entry.category.rawValue, systemImage: entry.category.icon)
                                .font(FarmFont.caption(12))
                                .foregroundColor(.farmGreen)
                            Label(entry.date.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                                .font(FarmFont.caption(12))
                                .foregroundColor(.secondary)
                        }
                        if !entry.tags.isEmpty {
                            HStack {
                                ForEach(entry.tags, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(FarmFont.caption(11))
                                        .foregroundColor(.farmGreen)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.farmGreen.opacity(0.1))
                                        .cornerRadius(6)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)

                    Button {
                        photoJournalVM.deleteEntry(entry)
                        presentationMode.wrappedValue.dismiss()
                    } label: {
                        Label("Delete Photo", systemImage: "trash")
                            .foregroundColor(.farmRed)
                    }
                    .padding()
                }
                .padding(.top)
            }
            .navigationTitle("Photo Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
    }
}

struct AddPhotoEntryView: View {
    @EnvironmentObject var photoJournalVM: PhotoJournalViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var title = ""
    @State private var caption = ""
    @State private var category: PhotoCategory = .bird
    @State private var selectedFlockId: UUID? = nil
    @State private var tagsText = ""
    @State private var selectedImage: UIImage? = nil
    @State private var showImagePicker = false
    @State private var errorMsg = ""

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    // Photo selector
                    Button { showImagePicker = true } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.secondary.opacity(0.08))
                                .frame(height: 180)
                            if let img = selectedImage {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(height: 180)
                                    .clipped()
                                    .cornerRadius(14)
                            } else {
                                VStack(spacing: 8) {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 32))
                                        .foregroundColor(.farmGreen.opacity(0.6))
                                    Text("Tap to add photo")
                                        .font(FarmFont.body())
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }

                    FarmInputField(placeholder: "Title *", text: $title, icon: "text.alignleft")

                    TextEditor(text: $caption)
                        .frame(minHeight: 80)
                        .font(FarmFont.body())
                        .padding(8)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(12)

                    // Category picker
                    Picker("Category", selection: $category) {
                        ForEach(PhotoCategory.allCases, id: \.self) { c in
                            Label(c.rawValue, systemImage: c.icon).tag(c)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .padding(12)
                    .background(Color.secondary.opacity(0.08))
                    .cornerRadius(12)

                    if !flockVM.flocks.isEmpty {
                        Picker("Flock (optional)", selection: $selectedFlockId) {
                            Text("No specific flock").tag(nil as UUID?)
                            ForEach(flockVM.flocks) { f in
                                Text(f.name).tag(f.id as UUID?)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .padding(12)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(12)
                    }

                    FarmInputField(placeholder: "Tags (comma separated)", text: $tagsText, icon: "tag.fill")

                    if !errorMsg.isEmpty {
                        Text(errorMsg).font(FarmFont.caption()).foregroundColor(.farmRed)
                    }

                    Button { save() } label: {
                        Text("Save Photo Entry")
                    }
                    .buttonStyle(FarmPrimaryButton())

                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle("New Photo Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
        .sheet(isPresented: $showImagePicker) {
            ImagePickerView(image: $selectedImage, onImageSelected: { _ in })
        }
    }

    private func save() {
        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMsg = "Enter a title for the photo entry"
            return
        }
        let tags = tagsText.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let imageData = selectedImage?.jpegData(compressionQuality: 0.7)
        let entry = PhotoEntry(
            date: Date(), title: title, caption: caption,
            category: category, flockId: selectedFlockId, imageData: imageData, tags: tags
        )
        photoJournalVM.addEntry(entry)
        presentationMode.wrappedValue.dismiss()
    }
}

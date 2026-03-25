import SwiftUI

struct FarmMapView: View {
    @EnvironmentObject var farmMapVM: FarmMapViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @State private var showAddZone = false
    @State private var selectedZone: FarmZone? = nil
    @State private var editingZone: FarmZone? = nil
    @State private var mapScale: CGFloat = 1.0
    @State private var mapOffset: CGSize = .zero
    @State private var isDragging = false

    var body: some View {
        VStack(spacing: 0) {
            // Legend
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ZoneType.allCases, id: \.self) { type in
                        HStack(spacing: 4) {
                            Circle()
                                .fill(type.color.opacity(0.8))
                                .frame(width: 10, height: 10)
                            Text(type.rawValue)
                                .font(FarmFont.caption(11))
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }

            // Map canvas
            GeometryReader { geo in
                ZStack {
                    // Farm background
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(hex: "#E8F5D9"))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.farmGreen.opacity(0.3), lineWidth: 2)
                        )

                    // Grid lines
                    FarmMapGrid()
                        .opacity(0.15)

                    // Zones
                    ForEach(farmMapVM.zones) { zone in
                        FarmZoneView(
                            zone: zone,
                            mapSize: geo.size,
                            isSelected: selectedZone?.id == zone.id,
                            onTap: {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    selectedZone = selectedZone?.id == zone.id ? nil : zone
                                }
                            },
                            onDragEnd: { newPos in
                                farmMapVM.moveZone(id: zone.id, to: newPos)
                            }
                        )
                    }

                    // Empty state overlay
                    if farmMapVM.zones.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "map.fill")
                                .font(.system(size: 36))
                                .foregroundColor(.farmGreen.opacity(0.4))
                            Text("Your Farm Map")
                                .font(FarmFont.headline())
                                .foregroundColor(.farmGreen.opacity(0.6))
                            Text("Tap + to add zones")
                                .font(FarmFont.caption())
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .cornerRadius(16)
                .scaleEffect(mapScale)
                .offset(mapOffset)
                .gesture(
                    MagnificationGesture()
                        .onChanged { value in
                            mapScale = min(3.0, max(0.5, value))
                        }
                )
            }
            .padding()
            .frame(height: 360)

            // Selected zone detail
            if let zone = selectedZone {
                ZoneDetailPanel(zone: zone, onEdit: { editingZone = zone }, onDelete: {
                    withAnimation {
                        farmMapVM.deleteZone(zone)
                        selectedZone = nil
                    }
                })
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            // Zone list
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(farmMapVM.zones) { zone in
                        ZoneListRow(zone: zone, flockVM: flockVM)
                            .onTapGesture {
                                withAnimation { selectedZone = zone }
                            }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Farm Map")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAddZone = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.farmGreen)
                }
            }
        }
        .sheet(isPresented: $showAddZone) {
            AddEditZoneView(zone: nil)
        }
        .sheet(item: $editingZone) { zone in
            AddEditZoneView(zone: zone)
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: selectedZone?.id)
    }
}

struct FarmMapGrid: View {
    var body: some View {
        GeometryReader { geo in
            let cols = 10
            let rows = 8
            let colW = geo.size.width / CGFloat(cols)
            let rowH = geo.size.height / CGFloat(rows)

            Path { path in
                for c in 0...cols {
                    path.move(to: CGPoint(x: CGFloat(c) * colW, y: 0))
                    path.addLine(to: CGPoint(x: CGFloat(c) * colW, y: geo.size.height))
                }
                for r in 0...rows {
                    path.move(to: CGPoint(x: 0, y: CGFloat(r) * rowH))
                    path.addLine(to: CGPoint(x: geo.size.width, y: CGFloat(r) * rowH))
                }
            }
            .stroke(Color.farmGreen, lineWidth: 0.5)
        }
    }
}

struct FarmZoneView: View {
    let zone: FarmZone
    let mapSize: CGSize
    let isSelected: Bool
    let onTap: () -> Void
    let onDragEnd: (CGPoint) -> Void

    @State private var dragOffset: CGSize = .zero
    @State private var isDragging = false

    var zoneRect: CGRect {
        CGRect(
            x: zone.x * mapSize.width + dragOffset.width,
            y: zone.y * mapSize.height + dragOffset.height,
            width: zone.width * mapSize.width,
            height: zone.height * mapSize.height
        )
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(zone.type.color.opacity(isSelected ? 0.5 : 0.3))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(zone.type.color, lineWidth: isSelected ? 2.5 : 1.5)
                )
                .frame(width: zoneRect.width, height: zoneRect.height)

            VStack(spacing: 2) {
                Image(systemName: zone.type.icon)
                    .font(.system(size: min(12, zoneRect.width * 0.2)))
                    .foregroundColor(zone.type.color)
                if zoneRect.width > 60 {
                    Text(zone.name)
                        .font(FarmFont.caption(min(11, zoneRect.width * 0.1)))
                        .foregroundColor(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 4)
                }
            }
        }
        .position(x: zoneRect.midX, y: zoneRect.midY)
        .scaleEffect(isSelected ? 1.04 : 1.0)
        .shadow(color: isSelected ? zone.type.color.opacity(0.4) : .clear, radius: 6)
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
        .onTapGesture { onTap() }
        .gesture(
            DragGesture()
                .onChanged { value in
                    dragOffset = value.translation
                    isDragging = true
                }
                .onEnded { value in
                    let newX = min(1.0 - zone.width, max(0, zone.x + value.translation.width / mapSize.width))
                    let newY = min(1.0 - zone.height, max(0, zone.y + value.translation.height / mapSize.height))
                    onDragEnd(CGPoint(x: newX, y: newY))
                    dragOffset = .zero
                    isDragging = false
                }
        )
    }
}

struct ZoneDetailPanel: View {
    let zone: FarmZone
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: zone.type.icon)
                .font(.system(size: 24))
                .foregroundColor(zone.type.color)
                .frame(width: 48, height: 48)
                .background(zone.type.color.opacity(0.12))
                .cornerRadius(12)

            VStack(alignment: .leading, spacing: 3) {
                Text(zone.name)
                    .font(FarmFont.headline())
                Text(zone.type.rawValue)
                    .font(FarmFont.caption())
                    .foregroundColor(.secondary)
                if !zone.notes.isEmpty {
                    Text(zone.notes)
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Button(action: onEdit) {
                Image(systemName: "pencil.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.farmGreen)
            }
            Button(action: onDelete) {
                Image(systemName: "trash.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.farmRed)
            }
        }
        .padding(14)
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(16)
        .padding(.horizontal)
    }
}

struct ZoneListRow: View {
    let zone: FarmZone
    let flockVM: FlockViewModel

    var assignedFlock: Flock? {
        guard let id = zone.flockId else { return nil }
        return flockVM.flocks.first { $0.id == id }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: zone.type.icon)
                .foregroundColor(zone.type.color)
                .frame(width: 36, height: 36)
                .background(zone.type.color.opacity(0.1))
                .cornerRadius(10)
            VStack(alignment: .leading, spacing: 2) {
                Text(zone.name).font(FarmFont.body(14))
                Text(zone.type.rawValue).font(FarmFont.caption(11)).foregroundColor(.secondary)
            }
            Spacer()
            if let flock = assignedFlock {
                HStack(spacing: 4) {
                    Text(flock.type.icon)
                    Text(flock.name)
                        .font(FarmFont.caption(11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(12).farmCard()
    }
}

// MARK: - Add/Edit Zone
struct AddEditZoneView: View {
    let zone: FarmZone?
    @EnvironmentObject var farmMapVM: FarmMapViewModel
    @EnvironmentObject var flockVM: FlockViewModel
    @Environment(\.presentationMode) var presentationMode

    @State private var name = ""
    @State private var type: ZoneType = .coop
    @State private var notes = ""
    @State private var selectedFlockId: UUID? = nil
    @State private var x = "0.1"
    @State private var y = "0.1"
    @State private var width = "0.2"
    @State private var height = "0.15"
    @State private var errorMsg = ""

    var isEditing: Bool { zone != nil }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    FarmInputField(placeholder: "Zone Name *", text: $name, icon: "map.fill")

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Zone Type")
                            .font(FarmFont.caption()).foregroundColor(.secondary)
                        Picker("Type", selection: $type) {
                            ForEach(ZoneType.allCases, id: \.self) { t in
                                HStack {
                                    Image(systemName: t.icon)
                                    Text(t.rawValue)
                                }.tag(t)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .padding(12)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(12)
                    }

                    // Position inputs
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Position on map (0.0 – 1.0 = left to right / top to bottom)")
                            .font(FarmFont.caption(11))
                            .foregroundColor(.secondary)
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("X pos").font(FarmFont.caption(10)).foregroundColor(.secondary)
                                FarmInputField(placeholder: "0.1", text: $x, keyboardType: .decimalPad)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Y pos").font(FarmFont.caption(10)).foregroundColor(.secondary)
                                FarmInputField(placeholder: "0.1", text: $y, keyboardType: .decimalPad)
                            }
                        }
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Width").font(FarmFont.caption(10)).foregroundColor(.secondary)
                                FarmInputField(placeholder: "0.2", text: $width, keyboardType: .decimalPad)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Height").font(FarmFont.caption(10)).foregroundColor(.secondary)
                                FarmInputField(placeholder: "0.15", text: $height, keyboardType: .decimalPad)
                            }
                        }
                    }

                    if !flockVM.flocks.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Assign Flock (optional)")
                                .font(FarmFont.caption()).foregroundColor(.secondary)
                            Picker("Flock", selection: $selectedFlockId) {
                                Text("None").tag(nil as UUID?)
                                ForEach(flockVM.flocks) { f in
                                    Text(f.name).tag(f.id as UUID?)
                                }
                            }
                            .pickerStyle(MenuPickerStyle())
                            .padding(12)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                        }
                    }

                    TextEditor(text: $notes)
                        .frame(minHeight: 70)
                        .font(FarmFont.body())
                        .padding(8)
                        .background(Color.secondary.opacity(0.08))
                        .cornerRadius(12)

                    if !errorMsg.isEmpty {
                        Text(errorMsg).font(FarmFont.caption()).foregroundColor(.farmRed)
                    }

                    Button { save() } label: {
                        Text(isEditing ? "Save Changes" : "Add Zone")
                    }
                    .buttonStyle(FarmPrimaryButton())

                    Spacer(minLength: 20)
                }
                .padding()
            }
            .navigationTitle(isEditing ? "Edit Zone" : "New Zone")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                }
            }
        }
        .onAppear { prefill() }
    }

    private func prefill() {
        guard let z = zone else { return }
        name = z.name; type = z.type; notes = z.notes
        selectedFlockId = z.flockId
        x = "\(z.x)"; y = "\(z.y)"; width = "\(z.width)"; height = "\(z.height)"
    }

    private func save() {
        guard !name.isEmpty else { errorMsg = "Enter a zone name"; return }
        guard let xD = Double(x), let yD = Double(y),
              let wD = Double(width), let hD = Double(height) else {
            errorMsg = "Enter valid position values"
            return
        }

        if let existing = zone {
            var updated = existing
            updated.name = name; updated.type = type; updated.notes = notes
            updated.flockId = selectedFlockId
            updated.x = xD; updated.y = yD; updated.width = wD; updated.height = hD
            farmMapVM.updateZone(updated)
        } else {
            farmMapVM.addZone(FarmZone(
                name: name, type: type, x: xD, y: yD, width: wD, height: hD,
                notes: notes, flockId: selectedFlockId
            ))
        }
        presentationMode.wrappedValue.dismiss()
    }
}

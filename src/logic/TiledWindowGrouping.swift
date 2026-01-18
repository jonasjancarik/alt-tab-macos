import Cocoa

struct TiledWindowGrouping {
    let edgeTolerance: CGFloat
    let minOverlapRatio: CGFloat

    init(edgeTolerance: CGFloat = 8, minOverlapRatio: CGFloat = 0.25) {
        self.edgeTolerance = edgeTolerance
        self.minOverlapRatio = minOverlapRatio
    }

    func groups(for windows: [Window]) -> [[Window]] {
        var visited = Set<ObjectIdentifier>()
        var result: [[Window]] = []

        for window in windows {
            let windowId = ObjectIdentifier(window)
            guard !visited.contains(windowId) else { continue }

            var queue: [Window] = [window]
            var group: [Window] = []

            while let current = queue.popLast() {
                let currentId = ObjectIdentifier(current)
                guard !visited.contains(currentId) else { continue }
                visited.insert(currentId)
                group.append(current)

                for candidate in windows {
                    let candidateId = ObjectIdentifier(candidate)
                    guard !visited.contains(candidateId) else { continue }
                    if canGroup(current, candidate) {
                        queue.append(candidate)
                    }
                }
            }

            result.append(group)
        }

        return result
    }

    private func canGroup(_ a: Window, _ b: Window) -> Bool {
        guard let frameA = frame(for: a), let frameB = frame(for: b) else { return false }
        guard sameScreen(a, b) else { return false }
        guard sharesSpace(a, b) else { return false }
        return isAdjacent(frameA, frameB)
    }

    private func frame(for window: Window) -> CGRect? {
        if window.isTabbed {
            return nil
        }
        guard let position = window.position, let size = window.size else { return nil }
        return CGRect(origin: position, size: size)
    }

    private func sameScreen(_ a: Window, _ b: Window) -> Bool {
        if let screenA = a.screenId, let screenB = b.screenId {
            return screenA == screenB
        }
        return true
    }

    private func sharesSpace(_ a: Window, _ b: Window) -> Bool {
        if a.isOnAllSpaces || b.isOnAllSpaces { return true }
        if a.spaceIds.contains(.max) || b.spaceIds.contains(.max) { return true }
        let aSpaces = Set(a.spaceIds)
        let bSpaces = Set(b.spaceIds)
        return !aSpaces.isDisjoint(with: bSpaces)
    }

    private func isAdjacent(_ a: CGRect, _ b: CGRect) -> Bool {
        let intersection = a.intersection(b)
        if intersection.width > edgeTolerance && intersection.height > edgeTolerance {
            return false
        }

        let verticalOverlap = overlapLength(a.minY, a.maxY, b.minY, b.maxY)
        let horizontalOverlap = overlapLength(a.minX, a.maxX, b.minX, b.maxX)

        let verticalEdgeTouch = abs(a.maxX - b.minX) <= edgeTolerance || abs(b.maxX - a.minX) <= edgeTolerance
        let horizontalEdgeTouch = abs(a.maxY - b.minY) <= edgeTolerance || abs(b.maxY - a.minY) <= edgeTolerance

        let minVerticalOverlap = min(a.height, b.height) * minOverlapRatio
        let minHorizontalOverlap = min(a.width, b.width) * minOverlapRatio

        if verticalEdgeTouch && verticalOverlap >= minVerticalOverlap {
            return true
        }
        if horizontalEdgeTouch && horizontalOverlap >= minHorizontalOverlap {
            return true
        }

        return false
    }

    private func overlapLength(_ minA: CGFloat, _ maxA: CGFloat, _ minB: CGFloat, _ maxB: CGFloat) -> CGFloat {
        let start = max(minA, minB)
        let end = min(maxA, maxB)
        return max(0, end - start)
    }
}

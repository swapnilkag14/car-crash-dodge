import 'package:flame/components.dart';

/// Safe removal for pooled components that are added and removed again and
/// again (enemies, obstacles, pickups).
///
/// Calling `removeFromParent` on a component that was added this frame (still
/// loading, or waiting to mount) cancels the pending add without ever calling
/// `onRemove`, so the component would never return to its pool: it would stay
/// counted as "alive" forever. [releaseToPool] instead waits until the
/// component has mounted, then removes it normally.
mixin PooledRemoval on Component {
  bool _removeOnMount = false;

  /// Removes the component (now, or as soon as it has mounted).
  void releaseToPool() {
    if (isMounted) {
      removeFromParent();
    } else if (parent != null) {
      // Added but not mounted yet: remove once it mounts.
      _removeOnMount = true;
    }
    // No parent: already removed (and released); nothing to do.
  }

  @override
  void onMount() {
    super.onMount();
    if (_removeOnMount) {
      _removeOnMount = false;
      removeFromParent();
    }
  }

  @override
  void onRemove() {
    _removeOnMount = false;
    super.onRemove();
  }
}

class_name ScreenFade
extends RefCounted
## Cambio scena con dissolvenza verso il nero e ritorno. Con `loading` il livello viene caricato sotto il nero e resta
## visibile un indicatore in basso a destra per almeno MIN_LOADING secondi. Con `reveal = false` il nero resta finché la
## nuova scena non lo ha rimpiazzato (l'intro ha il proprio nero).

const FADE_TIME := 0.65
const MIN_LOADING := 0.5

# Una sola transizione alla volta (la tastiera può ancora premere due volte il pulsante). Ritorna false se il caricamento fallisce.
static var busy := false

static func change_scene(tree: SceneTree, path: String, loading := false, reveal := true) -> bool:
	if busy:
		return false
	busy = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	tree.root.add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.modulate.a = 0.0
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _fade(tree, rect, 0.0, 1.0)
	var spinner: LoadingSpinner = null
	if loading:
		spinner = LoadingSpinner.new()
		layer.add_child(spinner)
	var started := Time.get_ticks_msec()
	ResourceLoader.load_threaded_request(path)
	while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS \
			or (loading and (Time.get_ticks_msec() - started) / 1000.0 < MIN_LOADING):
		await tree.process_frame
	var packed = ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED else null
	var ok: bool = packed is PackedScene
	if ok:
		tree.paused = false
		tree.change_scene_to_packed(packed)
		await tree.process_frame
		await tree.process_frame
	else:
		push_error("ScreenFade: caricamento fallito: " + path)
	if spinner:
		spinner.queue_free()
	if reveal or not ok:
		await _fade(tree, rect, 1.0, 0.0)
	layer.queue_free()
	busy = false
	return ok

static func _fade(tree: SceneTree, rect: ColorRect, from: float, to: float) -> void:
	var started := Time.get_ticks_msec()
	var k := 0.0
	while k < 1.0:
		await tree.process_frame
		k = clampf((Time.get_ticks_msec() - started) / 1000.0 / FADE_TIME, 0.0, 1.0)
		rect.modulate.a = lerpf(from, to, k)


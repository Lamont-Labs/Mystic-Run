"""Run in Unreal Editor with the Python plugin enabled, not in system Python."""
from pathlib import Path
import unreal
root = Path(__file__).resolve().parents[1]
assets = unreal.AssetToolsHelpers.get_asset_tools()
for filename, name, cls in [
    ("knight.glb","Knight",unreal.SkeletalMesh),
    ("skybridge_gateway.glb","Gateway",unreal.StaticMesh),
    ("relic_waystone.glb","Waystone",unreal.StaticMesh),
]:
    folder = f"/Game/MysticImports/{name}"
    job = unreal.AssetImportTask()
    job.set_editor_properties(dict(filename=str(root/"Imports"/filename),
        destination_path=folder, automated=True, replace_existing=True, save=True))
    assets.import_asset_tasks([job])
    files = unreal.EditorAssetLibrary.list_assets(folder, recursive=True)
    if not any(isinstance(unreal.EditorAssetLibrary.load_asset(p), cls) for p in files):
        raise RuntimeError(f"Import did not produce {cls.__name__}: {filename}; check Interchange settings.")
levels = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem)
if not unreal.EditorAssetLibrary.does_asset_exist("/Game/MysticBridge"):
    if not levels.new_level("/Game/MysticBridge"):
        raise RuntimeError("Could not save the benchmark map")

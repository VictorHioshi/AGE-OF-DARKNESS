extends SceneTree
## Ejecutor de pruebas automatizadas de Age of Darkness.
## Uso desde la raíz del proyecto:
##   godot --headless --path . --import
##   godot --headless --path . --script res://tests/test_runner.gd
## Termina con código de salida distinto de cero si falla cualquier comprobación.

const SUITES := [
        "res://tests/cases/test_data.gd",
        "res://tests/cases/test_expansion.gd",
        "res://tests/cases/test_captains.gd",
        "res://tests/cases/test_card_draft.gd",
        "res://tests/cases/test_expansion_economy.gd",
        "res://tests/cases/test_skill_kits.gd",
        "res://tests/cases/test_economy.gd",
        "res://tests/cases/test_fusion.gd",
        "res://tests/cases/test_formation.gd",
        "res://tests/cases/test_board_view.gd",
        "res://tests/cases/test_art.gd",
        "res://tests/cases/test_pact.gd",
        "res://tests/cases/test_combat.gd",
        "res://tests/cases/test_equipment.gd",
        "res://tests/cases/test_armory.gd",
        "res://tests/cases/test_specialties.gd",
        "res://tests/cases/test_tactics.gd",
        "res://tests/cases/test_battle_report.gd",
        "res://tests/cases/test_resonance.gd",
        "res://tests/cases/test_replay.gd",
        "res://tests/cases/test_soak.gd",
]


func _initialize() -> void:
        var started := Time.get_ticks_msec()
        print("=== Age of Darkness: Auto Chess - pruebas automatizadas ===")
        var filter := OS.get_environment("AOD_SUITE")
        var total_pass := 0
        var total_fail := 0
        var failed_suites: Array = []
        for path in SUITES:
                if filter != "" and not path.contains(filter):
                        continue
                var script = load(path)
                if script == null or not script.can_instantiate():
                        push_error("No se pudo cargar la suite: %s" % path)
                        total_fail += 1
                        failed_suites.append(path)
                        continue
                var suite = script.new()
                var suite_start := Time.get_ticks_msec()
                var result: Dictionary = suite.run()
                var suite_ms := Time.get_ticks_msec() - suite_start
                var p: int = int(result.get("passed", 0))
                var f: int = int(result.get("failed", 0))
                if p + f == 0:
                        f = 1
                        print("      - La suite no produjo resultados; revisar errores de ejecución.")
                total_pass += p
                total_fail += f
                var status := "OK" if f == 0 else "FALLO"
                print("  [%s] %s: %d aprobadas, %d fallidas (%.2f s)" % [status, suite.suite_name, p, f, suite_ms / 1000.0])
                for msg in result.get("messages", []):
                        print("      - %s" % msg)
                if f > 0:
                        failed_suites.append(suite.suite_name)
        var elapsed := (Time.get_ticks_msec() - started) / 1000.0
        print("------------------------------------------------------------")
        print("Total: %d aprobadas, %d fallidas en %.2f s" % [total_pass, total_fail, elapsed])
        if total_fail > 0:
                print("Suites con fallos: %s" % str(failed_suites))
                print("RESULTADO: FALLO")
                quit(1)
        else:
                print("RESULTADO: TODO CORRECTO")
                quit(0)

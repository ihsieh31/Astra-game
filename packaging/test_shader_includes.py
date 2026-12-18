import unittest

from audit import verify_shader_includes


class PackShaderIncludes(unittest.TestCase):
    def test_project_and_nested_local_includes(self):
        verify_shader_includes({
            "district/asphalt.gdshader": b'#include "res://weather/street_water.gdshaderinc"',
            "weather/street_water.gdshaderinc": b'\t# include "wave.gdshaderinc"',
            "weather/wave.gdshaderinc": b'// #include "nonexistent.gdshaderinc"',
        })

    def test_omission_fails(self):
        shaders = {"weather/ripples.gdshader": b'#include "street_water.gdshaderinc"'}
        with self.assertRaisesRegex(ValueError, r"weather/ripples.*weather/street_water"):
            verify_shader_includes(shaders)

    def test_block_comment_and_non_directive_strings(self):
        verify_shader_includes({
            "weather/ripples.gdshader": b'/*\n#include "ignored.gdshaderinc"\n*/\n'
                                       b'// #include "unneeded.gdshaderinc"\n',
        })

    def test_include_to_plaintext_or_outside_pack_is_rejected(self):
        for path in ("res://config.secret", "res://../outside.gdshaderinc"):
            with self.subTest(path=path), self.assertRaises(ValueError):
                verify_shader_includes({
                    "weather/ripples.gdshader": f'#include "{path}"'.encode(),
                    path.removeprefix("res://"): b"unused",
                })


if __name__ == "__main__":
    unittest.main()

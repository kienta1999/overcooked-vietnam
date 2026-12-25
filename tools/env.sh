# Software Vulkan so Forward+ can be rendered on a machine without a GPU.
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
gd_render() { xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy "$@"; }

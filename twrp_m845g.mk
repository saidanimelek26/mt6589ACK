$(call inherit-product, $(SRC_TARGET_DIR)/product/base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/embedded.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/languages_full.mk)
$(call inherit-product, device/supra/m845g/device.mk)

PRODUCT_NAME := twrp_m845g
PRODUCT_DEVICE := m845g
PRODUCT_BRAND := Supra
PRODUCT_MODEL := M845G
PRODUCT_MANUFACTURER := Supra

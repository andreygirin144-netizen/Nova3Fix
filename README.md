# Nova3Fix

Фикс-библиотека (`.dylib`) для запуска **N.O.V.A. 3 (v1.0.6, 64-bit)** на **iOS 15 / iOS 16+** без джейлбрейка.

![Platform](https://img.shields.io/badge/Platform-iOS%2015%2B%20%2F%2016%2B-red)
![Architecture](https://img.shields.io/badge/Arch-arm64-lightgrey)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

---

## Зачем это нужно

Последняя 64-битная версия **N.O.V.A. 3 (1.0.6)** вышла в 2018 году и на современных версиях iOS вылетает на экране загрузки с ошибкой `SIGABRT` (`_UIAfterCACommitQueue`), потому что движок игры обращается к интерфейсу `UIKit` из фонового потока. Начиная с iOS 15 система жёстко прерывает такие вызовы.

## Что исправляет `Nova3Fix.dylib`

- **Исправление вылета на старте (`UIView` / `UIWindow` / `UIViewController`):** перехватывает методы изменения иерархии интерфейса и принудительно перенаправляет их выполнение в главный поток (`main thread`)

---

## Протестировано

- **Устройство:** iPhone 14 Pro Max
- **Версия системы:** iOS 16.6.1
- **Способ установки:** TrollStore

---

## Примечание

Твик не модифицирует игровые ресурсы и не требует джейлбрейка (не зависит от CydiaSubstrate / ElleKit) — используется только стандартный Objective-C Runtime.

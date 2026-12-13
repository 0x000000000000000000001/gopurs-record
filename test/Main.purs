module Test.Main where

import Prelude

import Effect (Effect)
import Effect.Console as Effect.Console
import Examples as Examples
import Record (delete, disjointUnion, equal, get, insert, merge, modify, nub, rename, set, union)
import Record.Builder as Builder
import Record.Unsafe (unsafeHas)
import Record.Unsafe.Union (unsafeUnion)
import Test.Assert (assert')
import Type.Proxy (Proxy(..))

main :: Effect Unit
main = do
  let a = Proxy :: Proxy "a"
      b = Proxy :: Proxy "b"
      c = Proxy :: Proxy "c"
      w = Proxy :: Proxy "w"
      x = Proxy :: Proxy "x"
      y = Proxy :: Proxy "y"
      z = Proxy :: Proxy "z"

  -- Core Record operations (existing + expanded)
  assert' "insert, get" $
    get x (insert x 42 {}) == 42
  assert' "insert, modify, get" $
    get x (modify x (_ + 1) (insert x 42 {})) == 43
  assert' "set, get" $
    get x (set x 0 { x: 42 }) == 0
  assert' "set changes field type" $
    equal { x: "forty-two", y: true } (set x "forty-two" { x: 42, y: true })
  assert' "set, modify, get" $
    get x (modify x (_ + 1) (set x 0 { x: 42 })) == 1
  assert' "modify changes field type" $
    equal { x: "42", y: 1.5 } (modify x show { x: 42, y: 1.5 })
  assert' "delete, get" $
    get x (delete y { x: 42, y: 1337 }) == 42
  assert' "delete removes key" $
    not (unsafeHas "y" (delete y { x: 42, y: 1337 }))
  assert' "delete to empty" $
    equal {} (delete x { x: 42 })
  assert' "rename" $
    get y (rename x y { x: 42 }) == 42
  assert' "rename removes old key and preserves others" $
    let r = rename x y { x: 42, z: "keep" }
    in r.y == 42 && r.z == "keep" && not (unsafeHas "x" r) && unsafeHas "y" r
  assert' "rename same label" $
    equal { x: 42 } (rename x x { x: 42 })
  assert' "equal empty" $
    equal {} {}
  assert' "equal" $
    equal { a: 1, b: "b", c: true } { a: 1, b: "b", c: true }
  assert' "equal2" $
    not $ equal { a: 1, b: "b", c: true } { a: 1, b: "b", c: false }
  assert' "equal differs in first field" $
    not $ equal { a: 1, b: "b", c: true } { a: 2, b: "b", c: true }
  assert' "equal differs in middle field" $
    not $ equal { a: 1, b: "b", c: true } { a: 1, b: "x", c: true }
  assert' "equal multi-type including Number and nested Record" $
    equal { a: 0, b: 2.5, c: { x: "ok", y: false } } { a: 0, b: 2.5, c: { x: "ok", y: false } }
  assert' "merge" $
    equal { x: 1, y: "y" } (merge { y: "y" } { x: 1, y: 2 })
  assert' "merge with empty left and right" $
    equal { x: 1, y: "a" } (merge {} { x: 1, y: "a" })
      && equal { x: 1, y: "a" } (merge { x: 1, y: "a" } {})
  assert' "merge does not mutate inputs" $
    let left = { x: 1, y: "left" }
        right = { y: 2, z: true }
        merged = merge left right
    in merged.x == 1 && merged.y == "left" && merged.z
      && left.x == 1 && left.y == "left" && not (unsafeHas "z" left)
      && right.y == 2 && right.z && not (unsafeHas "x" right)
  assert' "union and nub" $
    let u :: { x :: Int, y :: String, y :: Int, z :: Boolean }
        u = union { x: 1, y: "y" } { y: 2, z: true }
        n :: { x :: Int, y :: String, z :: Boolean }
        n = nub u
    in equal { x: 1, y: "y", z: true } n
  assert' "disjointUnion" $
    let d :: { a :: Int, b :: String, c :: Boolean }
        d = disjointUnion { a: 5 } { b: "hi", c: true }
    in equal { a: 5, b: "hi", c: true } d
  assert' "disjointUnion with empty" $
    equal { a: 5 } (disjointUnion { a: 5 } {})
      && equal { a: 5 } (disjointUnion {} { a: 5 })
  assert' "unsafeUnion direct" $
    let u :: { x :: Int, y :: String }
        u = unsafeUnion { y: "win" } { x: 1, y: "lose" }
    in equal { x: 1, y: "win" } u
  assert' "unsafeHas1" $
    unsafeHas "a" { a: 42 }
  assert' "unsafeHas2" $
    not $ unsafeHas "b" { a: 42 }
  assert' "immutability of Record ops on input" $
    let orig = { x: 10, y: "hello" }
        rSet = set x 99 orig
        rMod = modify x (_ + 5) orig
        rIns = insert z true orig
        rDel = delete y orig
        rRen = rename x w orig
    in orig.x == 10 && orig.y == "hello"
      && not (unsafeHas "z" orig) && not (unsafeHas "w" orig)
      && rSet.x == 99 && rMod.x == 15 && rIns.z && rDel.x == 10 && rRen.w == 10

  -- Examples module sanity checks
  assert' "Examples" $
    Examples.gotX == 1
      && equal { x: 1 } Examples.insertedX
      && equal {} Examples.deletedX
      && equal { x: 1 } Examples.setX1
      && equal { x: unit } Examples.setX2
      && equal { x: 1 } Examples.modifyX
      && equal { x: 1, y: 1 } Examples.mergedXY

  -- Record.Builder operations
  let testBuilder = Builder.build (Builder.insert x 42
                                  >>> Builder.merge { y: true, z: "testing" }
                                  >>> Builder.delete y
                                  >>> Builder.modify x show
                                  >>> Builder.rename z y) {}

  assert' "Record.Builder" $
    testBuilder.x == "42" && testBuilder.y == "testing" && not (unsafeHas "z" testBuilder)

  assert' "Record.Builder.buildFromScratch" $
    let rec = Builder.buildFromScratch
          ( Builder.insert a 1
            >>> Builder.insert b 2.5
            >>> Builder.insert c "ok"
            >>> Builder.modify a (_ * 10)
            >>> Builder.rename c z
            >>> Builder.delete b
          )
    in equal { a: 10, z: "ok" } rec && not (unsafeHas "b" rec) && not (unsafeHas "c" rec)

  assert' "Record.Builder identity and composition" $
    let idRec = Builder.build identity { x: 7, y: "seven" }
        compRec = Builder.build (Builder.modify x (_ * 2) <<< Builder.insert x 3) { y: true }
    in equal { x: 7, y: "seven" } idRec && equal { x: 6, y: true } compRec

  assert' "Record.Builder.rename same label" $
    equal { x: 42, y: "ok" } (Builder.build (Builder.rename x x) { x: 42, y: "ok" })

  assert' "Record.Builder.merge" $
    let { x: bx, y: by, z: bz } = Builder.build (Builder.merge { x: 1, y: "y" }) { y: 2, z: true }
          :: { x :: Int, y :: String, z :: Boolean }
    in bx == 1 && by == "y" && bz

  assert' "Record.Builder.union and nub" $
    let { x: bx, y: by, z: bz } = Builder.build (Builder.union { x: 1, y: "y" }) { y: 2, z: true }
          :: { x :: Int, y :: String, y :: Int, z :: Boolean }
        nubbed = Builder.build (Builder.union { x: 1, y: "y" } >>> Builder.nub) { y: 2, z: true }
          :: { x :: Int, y :: String, z :: Boolean }
    in bx == 1 && by == "y" && bz && equal { x: 1, y: "y", z: true } nubbed

  assert' "Record.Builder.disjointUnion" $
    let rec = Builder.build (Builder.disjointUnion { a: 1, b: "two" }) { c: true }
    in equal { a: 1, b: "two", c: true } rec

  assert' "Record.Builder.flip merge" $
    let { x: bx, y: by, z: bz } = Builder.build (Builder.flip Builder.merge { x: 1, y: "y" }) { y: 2, z: true }
          :: { x :: Int, y :: Int, z :: Boolean }
    in bx == 1 && by == 2 && bz

  assert' "Record.Builder.flip union" $
    let { x: bx, y: by, z: bz } = Builder.build (Builder.flip Builder.union { x: 1, y: "y" }) { y: 2, z: true }
          :: { x :: Int, y :: Int, y :: String, z :: Boolean }
    in bx == 1 && by == 2 && bz

  assert' "Record.Builder.flip disjointUnion" $
    let rec = Builder.build (Builder.flip Builder.disjointUnion { a: 1 }) { b: "two" }
    in equal { a: 1, b: "two" } rec

  -- Immutability of input records after Builder.build (literal & builder-produced TypeRecord)
  assert' "Record.Builder.build preserves literal input immutability" $
    let orig = { x: 10, y: "orig", z: true }
        built = Builder.build
          ( Builder.modify x (_ + 90)
            >>> Builder.delete z
            >>> Builder.rename y w
            >>> Builder.insert a 3.5
          )
          orig
    in built.x == 100 && built.w == "orig" && built.a == 3.5
      && not (unsafeHas "y" built) && not (unsafeHas "z" built)
      && orig.x == 10 && orig.y == "orig" && orig.z
      && not (unsafeHas "w" orig) && not (unsafeHas "a" orig)

  assert' "Record.Builder.build preserves TypeRecord input immutability" $
    let base = Builder.buildFromScratch
          ( Builder.insert x 1
            >>> Builder.insert y "base"
            >>> Builder.insert z false
          )
        derived = Builder.build
          ( Builder.modify x (_ + 41)
            >>> Builder.delete z
            >>> Builder.rename y w
            >>> Builder.insert a "added"
          )
          base
    in derived.x == 42 && derived.w == "base" && derived.a == "added"
      && not (unsafeHas "y" derived) && not (unsafeHas "z" derived)
      && base.x == 1 && base.y == "base" && not base.z
      && not (unsafeHas "w" base) && not (unsafeHas "a" base)

  assert' "Record.Builder reuse across independent inputs" $
    let step = Builder.modify x (_ * 2) >>> Builder.insert y "tag"
        r1 = Builder.build step { x: 3 }
        r2 = Builder.build step { x: 5 }
    in equal { x: 6, y: "tag" } r1 && equal { x: 10, y: "tag" } r2

  Effect.Console.log "All tests passed!"

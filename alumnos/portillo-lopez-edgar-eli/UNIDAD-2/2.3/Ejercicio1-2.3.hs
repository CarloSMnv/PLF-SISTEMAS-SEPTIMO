module Ejercicio1 (sumarN) where

sumarN :: Int -> Int -> Int
sumarN n x = n + x

main :: IO ()
main = do
    print (sumarN 4 8)
    -- Resultado esperado: 12

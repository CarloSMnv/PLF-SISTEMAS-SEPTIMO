module Ejercicio3 (aplicarSiCumple) where

aplicarSiCumple :: (a -> Bool) -> (a -> a) -> a -> a
aplicarSiCumple pred f x =
    if pred x
        then f x
        else x

main :: IO ()
main = do
    print (aplicarSiCumple even (*6) 4)
    -- Resultado esperado: 24

    print (aplicarSiCumple even (*2) 2)
    -- Resultado esperado: 4
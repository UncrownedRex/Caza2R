using Godot;
using Godot.Collections;
using System;
using System.IO;
using FileAccess = System.IO.FileAccess;
using System.Security.Cryptography;
using System.Text;

namespace Caza2R.Partidas;

/// Almacén local. La validación del contenido pertenece al catálogo y al gameplay.
public partial class ArchivoRanuras : RefCounted
{
    private const int Version = 1;
    private const int MaxBytes = 16 * 1024 * 1024;
    private static readonly byte[] Firma = Encoding.ASCII.GetBytes("CAZA2RSV");
    private const int Cabecera = 8 + sizeof(int) + 32;
    public string Carpeta { get; set; } = "user://partidas";
    public string UltimoSello { get; private set; } = "";
    private string directorio => ProjectSettings.GlobalizePath(Carpeta);

    private string Ruta(int ranura) => Path.Combine(directorio, $"ranura-{ranura}.sav");

    private static Dictionary Resultado(string estado, string mensaje, string sello = "") =>
        new() { ["estado"] = estado, ["mensaje"] = mensaje, ["sello"] = sello };

    private static bool ErrorArchivo(Exception e) =>
        e is IOException or UnauthorizedAccessException or System.Security.SecurityException;

    private static string Validar(Callable validar, Dictionary datos, int ranura)
    {
        Variant resultado = validar.Call(datos, ranura);
        return resultado.VariantType == Variant.Type.String
            ? resultado.AsString()
            : "No se pudo validar el contenido de la partida.";
    }

    private static Dictionary Leer(string ruta, int ranura, Callable validar)
    {
        try
        {
            using var archivo = new FileStream(ruta, FileMode.Open, FileAccess.Read, FileShare.Read | FileShare.Delete);
            if (archivo.Length < Cabecera || archivo.Length > MaxBytes)
                return Resultado("dañada", "Tamaño de archivo inválido.", $"tam-{archivo.Length}");
            using var lector = new BinaryReader(archivo);
            int longitud = checked((int)archivo.Length);
            byte[] entero = lector.ReadBytes(longitud);
            if (entero.Length != longitud) return Resultado("dañada", "Lectura incompleta.");
            string sello = Convert.ToHexString(SHA256.HashData(entero));
            if (!entero.AsSpan(0, 8).SequenceEqual(Firma))
                return Resultado("dañada", "Cabecera desconocida.", sello);
            if (BitConverter.ToInt32(entero, 8) != Version)
                return Resultado("incompatible", "Versión de guardado incompatible.", sello);
            byte[] contenido = entero[Cabecera..];
            if (!SHA256.HashData(contenido).AsSpan().SequenceEqual(entero.AsSpan(12, 32)))
                return Resultado("dañada", "El contenido está incompleto o dañado.", sello);
            Dictionary datos;
            try
            {
                Variant valor = GD.BytesToVar(contenido);
                if (valor.VariantType != Variant.Type.Dictionary)
                    return Resultado("dañada", "Estructura de partida inválida.", sello);
                datos = valor.AsGodotDictionary();
            }
            catch (Exception e) when (e is not OutOfMemoryException)
            {
                // Una excepción del decodificador pertenece a esta ranura, igual que un Variant nulo.
                return Resultado("dañada", "No se pudo decodificar la partida.", sello);
            }
            string error = Validar(validar, datos, ranura);
            if (error.Length != 0)
                return Resultado("dañada", error, sello);
            var resultado = Resultado("válida", "", sello);
            resultado["datos"] = datos;
            return resultado;
        }
        catch (FileNotFoundException) { return Resultado("vacía", "Sin datos de partida."); }
        catch (DirectoryNotFoundException) { return Resultado("vacía", "Sin datos de partida."); }
        catch (Exception e) when (ErrorArchivo(e)) { return Resultado("error", "No se pudo leer la ranura. Comprueba sus permisos."); }
    }

    public Dictionary Inspeccionar(int ranura, bool respaldo, Callable validar) =>
        ranura is >= 1 and <= 3 ? Leer(Ruta(ranura) + (respaldo ? ".bak" : ""), ranura, validar)
                               : Resultado("error", "Ranura desconocida.");

    public string Escribir(int ranura, Dictionary datos, string selloEsperado, Callable validar)
    {
        if (ranura is < 1 or > 3) return "Ranura desconocida.";
        string error = Validar(validar, datos, ranura);
        if (error.Length != 0) return error;
        string destino = Ruta(ranura);
        string temporal = destino + ".tmp";
        try
        {
            Directory.CreateDirectory(directorio);
            using var bloqueo = new FileStream(destino + ".lock", FileMode.OpenOrCreate, FileAccess.ReadWrite, FileShare.None);
            var anterior = Leer(destino, ranura, validar);
            string estado = anterior["estado"].AsString();
            if (estado == "error") return anterior["mensaje"].AsString();
            if (anterior["sello"].AsString() != selloEsperado)
                return "La ranura cambió. Vuelve a seleccionarla.";
            byte[] contenido = GD.VarToBytes(datos);
            if (contenido.Length + Cabecera > MaxBytes) return "La partida supera el tamaño admitido.";
            try
            {
                using (var archivo = new FileStream(temporal, FileMode.Create, FileAccess.Write, FileShare.None))
                using (var escritor = new BinaryWriter(archivo))
                {
                    escritor.Write(Firma);
                    escritor.Write(Version);
                    escritor.Write(SHA256.HashData(contenido));
                    escritor.Write(contenido);
                    escritor.Flush();
                    archivo.Flush(true);
                }
                var prueba = Leer(temporal, ranura, validar);
                if (prueba["estado"].AsString() != "válida") return "Falló la verificación del archivo temporal.";
                if (estado == "vacía") File.Move(temporal, destino);
                else File.Replace(temporal, destino, estado == "válida" ? destino + ".bak" : null);
                UltimoSello = prueba["sello"].AsString();
                return "";
            }
            finally
            {
                // Solo el escritor con el cerrojo puede limpiar el temporal.
                try { File.Delete(temporal); } catch (Exception e) when (ErrorArchivo(e)) { }
            }
        }
        catch (Exception e) when (ErrorArchivo(e) || e is PlatformNotSupportedException)
        {
            return "No se pudo completar la escritura. Comprueba el espacio, los permisos y si otra instancia usa la ranura.";
        }
    }
}

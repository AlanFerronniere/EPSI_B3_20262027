> Northwind et Pubs : https://github.com/microsoft/sql-server-samples/tree/master/samples/databases/northwind-pubs

Vous pouvez éxécuter ces requêtes sur le serveur 172.16.130.77 avec epsi_sql / Pssql52#
Entraînez vous en ne prenant que l'énoncé de la requête et en analysant la structure de la BDD (les schémas de ces 2 BDD sont trouvables sur Google si vous n'arrivez pas à les générer dans vôtre outil de requêtage)
# Révision SQL - Requêtes sur Pubs

## 1. Requêtes de base et Filtres

### Tout sélectionner d'une table
```sql
-- Requête de base : tout d'une table
select * from employee;
```

---

## 2. Jointures (Joins)

### Jointure simple entre deux tables
```sql
-- Nom, prénom et description du travail
select lname, fname, job_desc
from employee e 
inner join jobs j on e.job_id = j.job_id;
```

### Jointures externes (Right Join)
```sql
-- Est-ce qu'il y a un métier qui n'est pas attribué à un employé ?
select job_desc
from employee e 
right join jobs j on e.job_id = j.job_id
where e.emp_id is null;
```

---

## 3. Fonctions d'agrégation et Groupement

### Nombre d'employés par métier
```sql
-- Combien d'employés par métier ?
select job_desc, count(emp_id)
from jobs j 
left join employee e on e.job_id = j.job_id
group by j.job_id, j.job_desc;
```

### Nombre de livres par auteur
```sql
-- Dans le même style : combien de livres par auteur ?
select a.au_fname, a.au_lname, count(ta.au_id) as nb_books
from authors a 
left join titleauthor ta on a.au_id = ta.au_id
group by a.au_id, a.au_fname, a.au_lname
order by nb_books desc;
```

### Nombre d'auteurs par maison d'édition
```sql
-- Le nombre d'auteurs par maison d'édition (publisher)
select pub_name, count(au_id) as nb_authors
from publishers p 
left join titles t on p.pub_id = t.pub_id
left join titleauthor ta on t.title_id = ta.title_id
group by p.pub_id, p.pub_name;
```

### Quantité vendue totale par livre
```sql
-- Quantité vendue totale par livre
-- Le isnull c'est pour les livres qui n'ont pas été vendus, on met 0
select title, isnull(sum(s.qty), 0) as total_qty
from titles t 
left join sales s on t.title_id = s.title_id
group by t.title_id, t.title;
```

### Recherche du meilleur magasin pour un auteur
```sql
-- On voudrait envoyer Marjorie Green en dédicace dans le magasin dans lequel elle vend
-- le plus de livres. Quel est le nom du magasin ?
select top 1 st.stor_name, sum(s.qty) as total_qty
from stores st
join sales s on st.stor_id = s.stor_id
join titles t on s.title_id = t.title_id
join titleauthor ta on t.title_id = ta.title_id
join authors a on ta.au_id = a.au_id
where a.au_fname = 'Marjorie' and a.au_lname = 'Green'
group by st.stor_id, st.stor_name
order by total_qty desc;
```

---

# Révision SQL - Requêtes sur Northwind

## 1. Requêtes de base et Filtres

### Tout sélectionner d'une table
```sql
--Requête de base : tout d'une table
select * from Products
```

### Sélection avec condition (Filtre)
```sql
--Requête de base : tout d'une table avec condition
-- cad un filtre qui enlève des lignes
select * from Products
where UnitPrice > 100
```

### Sélection de colonnes spécifiques
```sql
-- on ajoute une sélection des colonnes
select ProductID, ProductName, UnitPrice from Products
where UnitPrice > 100
```

### Utilisation d'Alias (Changer le nom des colonnes)
```sql
-- on peut changer le nom des colonnes dans le résultat
select ProductID as ID, ProductName as Name, UnitPrice as Price from Products
where UnitPrice > 100
```

### Trier les résultats
```sql
-- on peut trier les résultats
select ProductID as ID, ProductName as Name, UnitPrice as Price from Products
where UnitPrice > 100
order by UnitPrice desc --pour desc pour ordre décroissant, ou
                        -- asc pour ordre croissant
```

---

## 2. Jointures (Joins)

### Jointure simple entre deux tables
```sql
--jointure entre deux tables
select OrderID, CompanyName
from Orders inner join Customers on Orders.CustomerID = Customers.CustomerID
```

### Jointure entre trois tables
```sql
--jointure entre trois tables
select OrderID, CompanyName, FirstName, LastName
from Orders 
join Customers on Orders.CustomerID = Customers.CustomerID
join Employees on Orders.EmployeeID = Employees.EmployeeID
```

### Jointures externes (Left et Right Join)
```sql
--jointure left join ou right join
select CompanyName, OrderID
from Orders right join Customers on Orders.CustomerID = Customers.CustomerID
order by CompanyName

select CompanyName, OrderID
from Customers left join Orders on Orders.CustomerID = Customers.CustomerID
order by CompanyName
```

### Exemple complexe : Produits, Catégories et Fournisseurs
```sql
--Affichez le nom des produits avec le nom de la catégorie
--dans laquelle ils sont classés
select ProductName, CategoryName
from Products p join Categories c on p.CategoryID = c.CategoryID
    
--Ajoutez le nom du fournisseur (supplier) à la requête précédente
select ProductName, CategoryName, CompanyName as SupplierName
from Products p join Categories c on p.CategoryID = c.CategoryID
join Suppliers s on p.SupplierID = s.SupplierID
```

### Trouver les catégories sans produits
```sql
--En utilisant la première requête,
--Est ce qu'il y a des catégories sans produits ?
select ProductName, CategoryName
from Products p right join Categories c on p.CategoryID = c.CategoryID
where ProductName is null
```

---

## 3. Fonctions d'agrégation et Groupement

### Compter les enregistrements
```sql
--Count : combien de clients
select count(*) from Customers

--compter le nombre de pays différents
select count(distinct country) from customers
```

### Group By : Compter par groupe
```sql
--Compter par groupe: le group by
select country,count(*) from Customers
group by country
```

### Calculs statistiques (Moyenne, Somme)
```sql
--Prix moyen d'un produit
select avg(UnitPrice) from Products

--prix moyen d'un produit par catégorie
select c.CategoryName, avg(UnitPrice) from Products p
join Categories c on c.CategoryID=p.CategoryID
GROUP BY c.CategoryID, c.CategoryName

--Montant total de chaque commande
--OrderID, et le montant total de la commande
--somme des prix unitaires * quantité
select OrderID, sum(unitprice * quantity) from [Order Details] 
group by orderID
```

### Statistiques par client
```sql
--Combien de commande par client ?
--(attention à ceux qui n'ont jamais commandé)
select CompanyName, count(OrderID)
from Orders right join Customers on Orders.CustomerID = Customers.CustomerID
group by CompanyName, Customers.CustomerID
order by CompanyName

--Montant total de commande par client
--CompanyName, et le montant total de la commande
--somme des prix unitaires * quantité
select CompanyName, sum(Unitprice * Quantity)
from [Order Details] od
join Orders o on od.OrderID=o.OrderID
right join Customers c on o.CustomerID=c.CustomerID
group by CompanyName, c.CustomerID

--Combien de produits différents par client
select  CompanyName, count(distinct ProductID)
from [Order Details] od
join Orders o on od.OrderID=o.OrderID
right join Customers c on o.CustomerID=c.CustomerID
group by CompanyName, c.CustomerID
```

---

## 4. Opérations d'Ensemble et Sous-requêtes

### Union vs Union All (Fusion de résultats)
```sql
-- Fusionner la liste des villes des clients et des fournisseurs
-- UNION supprime les doublons (plus lent car doit trier)
select city from Customers
union
select city from Suppliers

-- UNION ALL garde tous les enregistrements, même en double (plus rapide)
select city from Customers
union all
select city from Suppliers
```

### Sous-requêtes avec IN
```sql
-- Trouver les produits qui appartiennent à des catégories spécifiques 
-- (ex: Condiments et Seafood) sans faire de jointure
select ProductName, UnitPrice 
from Products 
where CategoryID IN (
    select CategoryID from Categories 
    where CategoryName IN ('Condiments', 'Seafood')
)
```

### Sous-requêtes avec EXISTS
```sql
-- Afficher les fournisseurs qui ont au moins un produit en rupture de stock 
-- (UnitsInStock = 0)
select CompanyName 
from Suppliers s
where EXISTS (
    select 1 from Products p 
    where p.SupplierID = s.SupplierID 
    and p.UnitsInStock = 0
)
```

### Autres exemples UNION / UNION ALL
```sql
-- Fusionner les pays des clients et des employés
select Country from Customers
union
select Country from Employees

-- Liste de tous les noms de contacts (Clients + Fournisseurs)
select ContactName from Customers
union
select ContactName from Suppliers

-- Liste de toutes les villes d'origine (Employés + Fournisseurs)
select City from Employees
union
select City from Suppliers
```

### Autres exemples avec IN
```sql
-- Trouver les produits fournis par des entreprises basées en UK ou aux USA
select ProductName from Products 
where SupplierID IN (
    select SupplierID from Suppliers 
    where Country IN ('UK', 'USA')
)

-- Lister les commandes gérées par les employés nommés 'Fuller' ou 'King'
select OrderID, OrderDate from Orders
where EmployeeID IN (
    select EmployeeID from Employees 
    where LastName IN ('Fuller', 'King')
)

-- Trouver les clients situés dans des villes où Northwind a des employés
select CompanyName from Customers
where City IN (
    select City from Employees
)
```

### Autres exemples avec EXISTS
```sql
-- Trouver les catégories qui ont au moins un produit à plus de 100$
select CategoryName from Categories c
where EXISTS (
    select 1 from Products p 
    where p.CategoryID = c.CategoryID 
    and p.UnitPrice > 100
)

-- Trouver les commandes qui contiennent le produit 'Chai'
select OrderID, OrderDate from Orders o
where EXISTS (
    select 1 from [Order Details] od
    join Products p on od.ProductID = p.ProductID
    where od.OrderID = o.OrderID 
    and p.ProductName = 'Chai'
)

-- Lister les clients qui ont passé au moins une commande en 1997
select CompanyName from Customers c
where EXISTS (
    select 1 from Orders o 
    where o.CustomerID = c.CustomerID 
    and year(o.OrderDate) = 1997
)
```

---
## 5. Auto-jointures (Self-join)

### Lister les employés et leurs chefs
```sql
-- Afficher le nom/prénom de l'employé et le nom/prénom de son manager
-- On utilise un alias différent pour la même table (e pour employé, m pour manager)
-- On utilise LEFT JOIN pour ne pas oublier le grand patron (qui n'a pas de chef)
select 
    e.FirstName + ' ' + e.LastName as Employe,
    m.FirstName + ' ' + m.LastName as Manager
from Employees e
left join Employees m on e.ReportsTo = m.EmployeeID
```

### Nombre de subordonnés par manager
```sql
-- Compter combien d'employés sont sous la direction de chaque chef
select 
    m.FirstName + ' ' + m.LastName as Manager,
    count(e.EmployeeID) as NbSubordonnes
from Employees e
join Employees m on e.ReportsTo = m.EmployeeID
group by m.EmployeeID, m.FirstName, m.LastName
```
